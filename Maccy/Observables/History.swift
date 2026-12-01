// swiftlint:disable file_length
import AppKit.NSRunningApplication
import Defaults
import Foundation
import Logging
import Observation
import Sauce
import Settings
import SwiftData

@Observable
class History { // swiftlint:disable:this type_body_length
  static let shared = History()
  let logger = Logger(label: "org.p0deje.Maccy")

  var items: [HistoryItemDecorator] = []
  var selectedItem: HistoryItemDecorator? {
    willSet {
      selectedItem?.isSelected = false
      newValue?.isSelected = true
    }
  }

  var pinnedItems: [HistoryItemDecorator] { items.filter(\.isPinned) }
  var unpinnedItems: [HistoryItemDecorator] { items.filter(\.isUnpinned) }

  var searchQuery: String = "" {
    didSet {
      if searchQuery.isEmpty {
        throttler.cancel()
        updateSearchResults()
        AppState.shared.popup.resize(height: AppState.shared.popup.contentHeight)
      } else {
        throttler.throttle { [self] in
          updateSearchResults()
        }
      }
    }
  }

  var pressedShortcutItem: HistoryItemDecorator? {
    guard let event = NSApp.currentEvent else {
      return nil
    }

    let modifierFlags = event.modifierFlags
      .intersection(.deviceIndependentFlagsMask)
      .subtracting(.capsLock)

    guard HistoryItemAction(modifierFlags) != .unknown else {
      return nil
    }

    let key = Sauce.shared.key(for: Int(event.keyCode))
    return items.first { $0.shortcuts.contains(where: { $0.key == key }) }
  }

  private let search = Search()
  private let sorter = Sorter()
  private let throttler = Throttler(minimumDelay: 0.2)

  @ObservationIgnored
  private var sessionLog: [Int: HistoryItem] = [:]

  // The distinction between `all` and `items` is the following:
  // - `all` stores all history items, even the ones that are currently hidden by a search
  // - `items` stores only visible history items, updated during a search
  @ObservationIgnored
  var all: [HistoryItemDecorator] = []

  init() {
    Task {
      for await _ in Defaults.updates(.pasteByDefault, initial: false) {
        updateShortcuts()
      }
    }

    Task {
      for await _ in Defaults.updates(.sortBy, initial: false) {
        try? await load()
      }
    }

    Task {
      for await _ in Defaults.updates(.pinTo, initial: false) {
        try? await load()
      }
    }

    Task {
      for await _ in Defaults.updates(.showSpecialSymbols, initial: false) {
        for item in items {
          await updateTitle(item: item, title: item.item.generateTitle())
        }
      }
    }

    Task {
      for await _ in Defaults.updates(.imageMaxHeight, initial: false) {
        for item in items {
          await item.cleanupImages()
        }
      }
    }
  }

  @MainActor
  func load() async throws {
    try cleanupOrphanedContents()
    try migrateLargeInlineContents()

    let descriptor = FetchDescriptor<HistoryItem>()
    let results = try Storage.shared.context.fetch(descriptor)
    migrateImageTitlesToRecognizedText(in: results)
    let sortedResults = sorter.sort(results)
    normalizePinnedOrder(in: sortedResults)
    all = sortedResults.map { HistoryItemDecorator($0) }
    items = all

    limitHistorySize(to: Defaults[.size])

    updateShortcuts()
    // Ensure that panel size is proper *after* loading all items.
    Task {
      AppState.shared.popup.needsResize = true
    }
  }

  @MainActor
  private func limitHistorySize(to maxSize: Int) {
    let unpinned = all.filter(\.isUnpinned)
    if unpinned.count >= maxSize {
      unpinned[maxSize...].forEach(delete)
    }
  }

  @MainActor
  func insertIntoStorage(_ item: HistoryItem) throws {
    logger.info("Inserting item with id '\(item.title)'")
    Storage.shared.context.insert(item)
    Storage.shared.context.processPendingChanges()
    try? Storage.shared.context.save()
  }

  @MainActor
  private func migrateImageTitlesToRecognizedText(in historyItems: [HistoryItem]) {
    var needsSave = false

    // Older builds stored image OCR output in title. Keep it searchable without showing it as the title.
    for item in historyItems where item.recognizedText == nil && !item.title.isEmpty && item.hasImageData {
      item.recognizedText = item.title
      item.title = ""
      needsSave = true
    }

    if needsSave {
      try? Storage.shared.context.save()
    }
  }

  @discardableResult
  @MainActor
  func add(_ item: HistoryItem) -> HistoryItemDecorator {
    if #available(macOS 15.0, *) {
      try? History.shared.insertIntoStorage(item)
    } else {
      // On macOS 14 the history item needs to be inserted into storage directly after creating it.
      // It was already inserted after creation in Clipboard.swift
    }

    var removedItemIndex: Int?
    if let existingHistoryItem = findSimilarItem(item) {
      let modifiedHistoryItem = isModified(item)
      if modifiedHistoryItem == nil {
        let replacedContents = item.contents
        item.contents = existingHistoryItem.contents
        replacedContents.forEach { content in
          deleteContentFromStorage(content)
        }
      }
      item.firstCopiedAt = existingHistoryItem.firstCopiedAt
      item.numberOfCopies += existingHistoryItem.numberOfCopies
      item.pin = existingHistoryItem.pin
      item.pinOrder = existingHistoryItem.pinOrder
      item.recognizedText = existingHistoryItem.recognizedText
      item.title = existingHistoryItem.title
      if !item.fromMaccy {
        item.application = existingHistoryItem.application
      }
      logger.info("Removing duplicate item '\(item.title)'")
      deleteFromStorage(existingHistoryItem, includingContents: modifiedHistoryItem != nil)
      removeFromSessionLog(existingHistoryItem)
      removedItemIndex = all.firstIndex(where: { $0.item == existingHistoryItem })
      if let removedItemIndex {
        all.remove(at: removedItemIndex)
      }
    } else {
      Task {
        Notifier.notify(body: item.title, sound: .write)
      }
    }

    if item.hasImageData {
      item.recognizeTextForSearchIfNeeded()
    }

    // Remove exceeding items. Do this after the item is added to avoid removing something
    // if a duplicate was found as then the size already stayed the same.
    limitHistorySize(to: Defaults[.size] - 1)

    addToSessionLog(item)

    var itemDecorator: HistoryItemDecorator
    if let pin = item.pin {
      itemDecorator = HistoryItemDecorator(item, shortcuts: KeyShortcut.create(character: pin))
      // Keep pins in the same place.
      if let removedItemIndex {
        all.insert(itemDecorator, at: removedItemIndex)
      }
    } else {
      itemDecorator = HistoryItemDecorator(item)

      let sortedItems = sorter.sort(all.map(\.item) + [item])
      if let index = sortedItems.firstIndex(of: item) {
        all.insert(itemDecorator, at: index)
      }

      items = all
      updateUnpinnedShortcuts()
      AppState.shared.popup.needsResize = true
    }

    return itemDecorator
  }

  @MainActor
  private func withLogging(_ msg: String, _ block: () throws -> Void) rethrows {
    func dataCounts() -> String {
      let historyItemCount = try? Storage.shared.context.fetchCount(FetchDescriptor<HistoryItem>())
      let historyContentCount = try? Storage.shared.context.fetchCount(FetchDescriptor<HistoryItemContent>())
      return "HistoryItem=\(historyItemCount ?? 0) HistoryItemContent=\(historyContentCount ?? 0)"
    }

    logger.info("\(msg) Before: \(dataCounts())")
    try? block()
    logger.info("\(msg) After: \(dataCounts())")
  }

  @MainActor
  func clear() {
    withLogging("Clearing history") {
      all.filter(\.isUnpinned).forEach { item in
        cleanup(item)
      }

      let descriptor = FetchDescriptor<HistoryItem>(
        predicate: #Predicate { $0.pin == nil }
      )
      if let unpinnedHistoryItems = try? Storage.shared.context.fetch(descriptor) {
        unpinnedHistoryItems.forEach { item in
          deleteFromStorage(item)
        }
      }
      all.removeAll(where: \.isUnpinned)
      sessionLog.removeValues { $0.pin == nil }
      items = all

      try? cleanupOrphanedContents()
      Storage.shared.context.processPendingChanges()
      try? Storage.shared.context.save()
    }

    Clipboard.shared.clear()
    AppState.shared.popup.close()
    Task {
      AppState.shared.popup.needsResize = true
    }
  }

  @MainActor
  func clearAll() {
    withLogging("Clearing all history") {
      all.forEach { item in
        cleanup(item)
      }
      if let historyItems = try? Storage.shared.context.fetch(FetchDescriptor<HistoryItem>()) {
        historyItems.forEach { item in
          deleteFromStorage(item)
        }
      }
      all.removeAll()
      sessionLog.removeAll()
      items = all

      try? cleanupOrphanedContents()
      Storage.shared.context.processPendingChanges()
      try? Storage.shared.context.save()
    }

    Clipboard.shared.clear()
    AppState.shared.popup.close()
    Task {
      AppState.shared.popup.needsResize = true
    }
  }

  @MainActor
  func delete(_ item: HistoryItemDecorator?) {
    guard let item else { return }

    cleanup(item)
    withLogging("Removing history item") {
      deleteFromStorage(item.item)
      Storage.shared.context.processPendingChanges()
      try? Storage.shared.context.save()
    }

    all.removeAll { $0 == item }
    items.removeAll { $0 == item }
    sessionLog.removeValues { $0 == item.item }

    updateUnpinnedShortcuts()
    Task {
      AppState.shared.popup.needsResize = true
    }
  }

  @MainActor
  private func cleanup(_ item: HistoryItemDecorator) {
    item.cleanupImages()
  }

  @MainActor
  func select(_ item: HistoryItemDecorator?) {
    guard let item else {
      return
    }

    let modifierFlags = NSApp.currentEvent?.modifierFlags
      .intersection(.deviceIndependentFlagsMask)
      .subtracting([.capsLock, .numericPad, .function]) ?? []

    if modifierFlags.isEmpty {
      AppState.shared.popup.close()
      Clipboard.shared.copy(item.item, removeFormatting: Defaults[.removeFormattingByDefault])
      if Defaults[.pasteByDefault] {
        Clipboard.shared.paste()
      }
    } else {
      perform(HistoryItemAction(modifierFlags), on: item)
      return
    }

    Task {
      searchQuery = ""
    }
  }

  @MainActor
  func perform(_ action: HistoryItemAction, on item: HistoryItemDecorator) {
    switch action {
    case .copy:
      AppState.shared.popup.close()
      Clipboard.shared.copy(item.item)
    case .paste:
      AppState.shared.popup.close()
      Clipboard.shared.copy(item.item)
      Clipboard.shared.paste()
    case .pasteWithoutFormatting:
      AppState.shared.popup.close()
      Clipboard.shared.copy(item.item, removeFormatting: true)
      Clipboard.shared.paste()
    case .unknown:
      return
    }

    Task {
      searchQuery = ""
    }
  }

  @MainActor
  func togglePin(_ item: HistoryItemDecorator?) {
    guard let item else { return }

    item.togglePin()

    let sortedItems = sorter.sort(all.map(\.item))
    if let currentIndex = all.firstIndex(of: item),
       let newIndex = sortedItems.firstIndex(of: item.item) {
      all.remove(at: currentIndex)
      all.insert(item, at: newIndex)
    }

    normalizePinnedOrder(in: all.map(\.item))
    items = all

    searchQuery = ""
    updateUnpinnedShortcuts()
    if item.isUnpinned {
      AppState.shared.scrollTarget = item.id
    }
  }

  @MainActor
  func movePinned(itemWithID sourceID: UUID, toPinnedIndex pinnedIndex: Int) {
    var reorderedPinnedItems = all.filter(\.isPinned)
    guard let sourceIndex = reorderedPinnedItems.firstIndex(where: { $0.id == sourceID }) else {
      return
    }

    let clampedPinnedIndex = min(max(pinnedIndex, 0), reorderedPinnedItems.count)
    if clampedPinnedIndex == sourceIndex || clampedPinnedIndex == sourceIndex + 1 {
      return
    }

    let item = reorderedPinnedItems.remove(at: sourceIndex)
    let destinationIndex = clampedPinnedIndex > sourceIndex ? clampedPinnedIndex - 1 : clampedPinnedIndex
    reorderedPinnedItems.insert(item, at: destinationIndex)

    replacePinnedItems(with: reorderedPinnedItems)
  }

  @MainActor
  private func findSimilarItem(_ item: HistoryItem) -> HistoryItem? {
    let descriptor = FetchDescriptor<HistoryItem>()
    if let all = try? Storage.shared.context.fetch(descriptor) {
      let duplicates = all.filter({ $0 == item || $0.supersedes(item) })
      if duplicates.count > 1 {
        return duplicates.first(where: { $0 != item })
      } else {
        return isModified(item)
      }
    }

    return item
  }

  private func isModified(_ item: HistoryItem) -> HistoryItem? {
    if let modified = item.modified, sessionLog.keys.contains(modified) {
      return sessionLog[modified]
    }

    return nil
  }

  @MainActor
  private func cleanupOrphanedContents() throws {
    let descriptor = FetchDescriptor<HistoryItemContent>(
      predicate: #Predicate { $0.item == nil }
    )
    let orphanedContents = try Storage.shared.context.fetch(descriptor)
    orphanedContents.forEach(deleteContentFromStorage)
    Storage.shared.context.processPendingChanges()
    try Storage.shared.context.save()
  }

  @MainActor
  private func migrateLargeInlineContents() throws {
    let descriptor = FetchDescriptor<HistoryItemContent>()
    let contents = try Storage.shared.context.fetch(descriptor)
    var needsSave = false

    for content in contents {
      guard let value = content.value,
            value.count > HistoryItemContent.externalStorageThreshold else {
        continue
      }

      content.setValue(value)
      needsSave = true
    }

    guard needsSave else {
      return
    }

    Storage.shared.context.processPendingChanges()
    try Storage.shared.context.save()
  }

  @MainActor
  private func deleteFromStorage(_ item: HistoryItem, includingContents: Bool = true) {
    if includingContents {
      item.contents.forEach { content in
        deleteContentFromStorage(content)
      }
    }

    Storage.shared.context.delete(item)
  }

  @MainActor
  private func deleteContentFromStorage(_ content: HistoryItemContent) {
    content.deleteStoredValueFile()
    Storage.shared.context.delete(content)
  }

  private func addToSessionLog(_ item: HistoryItem) {
    sessionLog[Clipboard.shared.changeCount] = item
  }

  private func removeFromSessionLog(_ item: HistoryItem) {
    sessionLog.removeValues { $0 == item }
  }

  private func updateSearchResults() {
    updateItems(search.search(string: searchQuery, within: all))

    if searchQuery.isEmpty {
      AppState.shared.selection = unpinnedItems.first?.id
    } else {
      AppState.shared.highlightFirst()
    }

    AppState.shared.popup.needsResize = true
  }

  private func updateItems(_ newItems: [Search.SearchResult]) {
    items = newItems.map { result in
      let item = result.object
      item.highlight(searchQuery, result.ranges)

      return item
    }

    updateUnpinnedShortcuts()
  }

  private func updateShortcuts() {
    for item in pinnedItems {
      if let pin = item.item.pin {
        item.shortcuts = KeyShortcut.create(character: pin)
      }
    }

    updateUnpinnedShortcuts()
  }

  @MainActor
  private func updateTitle(item: HistoryItemDecorator, title: String) {
    item.title = title
    item.item.title = title
  }

  @MainActor
  private func normalizePinnedOrder(in historyItems: [HistoryItem]) {
    let pinnedHistoryItems = historyItems.filter { $0.pin != nil }
    var needsSave = false

    for (index, item) in pinnedHistoryItems.enumerated() {
      if item.pinOrder != index {
        item.pinOrder = index
        needsSave = true
      }
    }

    for item in historyItems where item.pin == nil && item.pinOrder != nil {
      item.pinOrder = nil
      needsSave = true
    }

    if needsSave {
      Storage.shared.context.processPendingChanges()
      try? Storage.shared.context.save()
    }
  }

  @MainActor
  private func replacePinnedItems(with reorderedPinnedItems: [HistoryItemDecorator]) {
    let unpinnedItems = all.filter(\.isUnpinned)
    if Defaults[.pinTo] == .bottom {
      all = unpinnedItems + reorderedPinnedItems
    } else {
      all = reorderedPinnedItems + unpinnedItems
    }

    normalizePinnedOrder(in: all.map(\.item))

    if searchQuery.isEmpty {
      items = all
    } else {
      updateItems(search.search(string: searchQuery, within: all))
    }
  }

  private func updateUnpinnedShortcuts() {
    let visibleUnpinnedItems = unpinnedItems.filter(\.isVisible)
    for item in visibleUnpinnedItems {
      item.shortcuts = []
    }

    var index = 1
    for item in visibleUnpinnedItems.prefix(10) {
      item.shortcuts = KeyShortcut.create(character: String(index))
      index += 1
    }
  }
}

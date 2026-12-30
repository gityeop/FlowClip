import AppKit
import Defaults
import Observation
import SwiftData

@Observable
class QueueClipboard {
  static let shared = QueueClipboard()
  static let undoPeriod: TimeInterval = 9

  struct QueueItem: Identifiable, Hashable {
    let id: UUID
    var split: SplitSource?
    var lineIndices: [Int] = []
    let item: HistoryItem
    let content: QueueItemContent
    var isPasted: Bool = false
    // The history item this was added from, so the history list can show its queue position.
    var sourceID: PersistentIdentifier?

    init(item: HistoryItem, sourceID: PersistentIdentifier? = nil, id: UUID = UUID()) {
      self.id = id
      self.item = item
      self.content = QueueItemContent(item)
      self.sourceID = sourceID
    }
  }

  // All lines from one copy share its original, including rich text and whitespace.
  final class SplitSource: Hashable {
    let id: UUID
    let original: HistoryItem
    let lines: [String]
    let lineIDs: [UUID]

    init(_ entry: QueueItem, lines: [String]) {
      id = entry.id
      original = entry.item
      self.lines = lines
      lineIDs = lines.map { _ in UUID() }
    }

    static func == (lhs: SplitSource, rhs: SplitSource) -> Bool { lhs === rhs }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    deinit {
      original.contents.forEach { $0.deleteStoredValueFile() }
    }
  }

  @ObservationIgnored private var splitObservation: Defaults.Observation?

  init() {
    splitObservation = Defaults.observe(.queueAutoSplitText, options: []) { [weak self] change in
      self?.applySplit(change.newValue)
    }
  }

  // One ⌘V: the item and the separators that go around it.
  struct Paste {
    let leadingSeparator: String?
    let item: HistoryItem
    let trailingSeparator: String?
  }

  private enum Removal {
    case single(QueueItem, before: [UUID], newestFirst: Bool)
    case all([QueueItem], newestFirst: Bool)
  }

  // Paste order: pasted items first, then the waiting ones with the next to paste in front.
  private(set) var items: [QueueItem] = []
  private(set) var lastAddedID: UUID?
  private(set) var clearGeneration = 0
  // Counts pastes that had nothing to paste, so the window can shake its head.
  private(set) var refusals = 0
  // Keys and clicks are only followed while the window is open, so what is owed doesn't outlive
  // a switch. "Paste all" also works with the window closed.
  var isModeActive: Bool = false {
    didSet {
      owedSeparatorApp = nil
    }
  }

  private var removals: [Removal] = []
  @ObservationIgnored private var removalExpiry: DispatchWorkItem?

  // The last item is pasted without a separator. If more items arrive and are pasted into the
  // same app, the next paste starts with the one that was left out.
  @ObservationIgnored private var owedSeparatorApp: pid_t?

  var canUndoRemoval: Bool { !removals.isEmpty }

  var arrangement: QueueArrangement {
    QueueArrangement(
      items: items,
      newestFirst: Defaults[.queuePasteLifo],
      repeats: Defaults[.queueCyclePaste],
      separator: QueueSeparator.currentValue
    )
  }

  // MARK: - Adding

  func add(_ item: HistoryItem, sourceID: PersistentIdentifier? = nil) {
    let queueItem = QueueItem(item: item, sourceID: sourceID)
    let additions = Defaults[.queueAutoSplitText] ? expanded(queueItem) : [queueItem]
    let firstPending = items.firstIndex { !$0.isPasted } ?? items.count
    items.insert(contentsOf: additions, at: Defaults[.queuePasteLifo] ? firstPending : items.count)
    lastAddedID = Defaults[.queuePasteLifo] ? additions.first?.id : additions.last?.id
  }

  var pendingCount: Int {
    items.filter { !$0.isPasted }.count
  }

  func contains(_ historyItem: HistoryItem) -> Bool {
    let id = historyItem.persistentModelID
    return items.contains { $0.sourceID == id }
  }

  // 1-based position in paste order among items not pasted yet.
  func pendingPosition(of historyItem: HistoryItem) -> Int? {
    let id = historyItem.persistentModelID
    return items.filter { !$0.isPasted }.firstIndex { $0.sourceID == id }.map { $0 + 1 }
  }

  // Adds a copy of a history item, or removes it if it's already queued. The queue owns
  // and later deletes its items' stored files, so it never holds the history's own item.
  func toggle(_ historyItem: HistoryItem) {
    let id = historyItem.persistentModelID
    if contains(historyItem) {
      items.filter { $0.sourceID == id }.forEach(deleteStoredFiles)
      items.removeAll { $0.sourceID == id }
      return
    }

    let copy = HistoryItem(contents: historyItem.contents.map { content in
      HistoryItemContent(type: content.type, value: content.resolvedValue)
    })
    copy.application = historyItem.application
    copy.title = historyItem.title
    add(copy, sourceID: id)
  }

  func addFromClipboard(_ item: HistoryItem) {
    add(item)
  }

  private func applySplit(_ enabled: Bool) {
    items = enabled ? items.flatMap(expanded) : joined(items)
  }

  private func expanded(_ entry: QueueItem) -> [QueueItem] {
    let source: SplitSource
    var indices: [Int]
    if let existing = entry.split {
      source = existing
      indices = entry.lineIndices
      if indices.count == 1 { return [entry] }
      deleteStoredFiles(entry)
    } else {
      guard entry.content.kind == .text else { return [entry] }
      let lines = QueueTextSplitter.split(item: entry.item)
      guard lines.count > 1 else { return [entry] }
      source = SplitSource(entry, lines: lines)
      indices = Array(lines.indices)
    }
    if Defaults[.queuePasteLifo] { indices.reverse() }
    return indices.map { index in
      makeEntry(source, indices: [index], like: entry)
    }
  }

  private func joined(_ entries: [QueueItem]) -> [QueueItem] {
    // Keep pasted and waiting lines separate so toggling never repeats a paste.
    struct Group: Hashable {
      let id: UUID
      let pasted: Bool
    }
    var groups: [Group: [QueueItem]] = [:]
    for entry in entries {
      if let source = entry.split {
        groups[Group(id: source.id, pasted: entry.isPasted), default: []].append(entry)
      }
    }
    return entries.compactMap { entry in
      guard let source = entry.split else { return entry }
      let key = Group(id: source.id, pasted: entry.isPasted)
      guard let group = groups.removeValue(forKey: key) else { return nil }
      guard group.count > 1 else { return entry }
      let indices = group.flatMap(\.lineIndices).sorted()
      let result = makeEntry(source, indices: indices, like: entry)
      group.forEach(deleteStoredFiles)
      return result
    }
  }

  private func makeEntry(_ source: SplitSource, indices: [Int], like entry: QueueItem) -> QueueItem {
    let item: HistoryItem
    let complete = indices.count == source.lines.count
    if complete {
      item = source.original
    } else {
      let text = indices.map { source.lines[$0] }.joined(separator: "\n")
      item = HistoryItem(contents: [
        HistoryItemContent(type: NSPasteboard.PasteboardType.string.rawValue, value: Data(text.utf8))
      ])
      item.application = source.original.application
      item.title = item.generateTitle()
    }
    let id = complete ? source.id : source.lineIDs[indices[0]]
    var result = QueueItem(item: item, sourceID: entry.sourceID, id: id)
    result.split = source
    result.lineIndices = indices
    result.isPasted = entry.isPasted
    return result
  }

  // MARK: - Pasting

  // Takes the next item for a paste into the given app. Nil if nothing is left.
  func takeNext(for app: pid_t?) -> Paste? {
    if pendingCount == 0, Defaults[.queueCyclePaste] {
      markAll(pasted: false)
    }
    guard let index = items.firstIndex(where: { !$0.isPasted }) else {
      refuse()
      return nil
    }

    let separator = arrangement.separator
    let isFollowed = index < items.count - 1 || Defaults[.queueCyclePaste]
    let paste = Paste(
      leadingSeparator: settleOwedSeparator(for: app),
      item: items[index].item,
      trailingSeparator: isFollowed && !separator.isEmpty ? separator : nil
    )

    items[index].isPasted = true
    if !isFollowed {
      owedSeparatorApp = app
    }
    startOverIfNeeded()
    return paste
  }

  // Takes every waiting item that has text, joined for a single paste. Nil if there is none.
  func takeAll(for app: pid_t?) -> String? {
    let arrangement = arrangement
    let bulk = arrangement.bulk
    guard !bulk.isEmpty else {
      refuse()
      return nil
    }

    var text = settleOwedSeparator(for: app) ?? ""
    text += bulk.compactMap { QueueItemContent.pasteText(of: $0.item) }.joined(separator: arrangement.separator)

    if arrangement.repeats {
      // The round is over, images included, and the next one starts from the top.
      markAll(pasted: false)
      return text + arrangement.separator
    }

    let taken = Set(bulk.map(\.id))
    for index in items.indices where taken.contains(items[index].id) {
      items[index].isPasted = true
    }
    movePastedToFront()
    owedSeparatorApp = app
    return text
  }

  // Makes an item the next one to paste. Everything after it follows.
  func startPasting(from id: UUID) {
    guard let start = items.firstIndex(where: { $0.id == id }) else {
      return
    }
    for index in items.indices {
      items[index].isPasted = index < start
    }
  }

  // The separator is only due right behind the last paste.
  func insertionPointMoved(in app: pid_t?) {
    if owedSeparatorApp != nil, owedSeparatorApp == app {
      owedSeparatorApp = nil
    }
  }

  var isSeparatorOwed: Bool { owedSeparatorApp != nil }

  private func settleOwedSeparator(for app: pid_t?) -> String? {
    defer { owedSeparatorApp = nil }
    let separator = arrangement.separator
    guard let owedSeparatorApp, owedSeparatorApp == app, !separator.isEmpty else {
      return nil
    }
    return separator
  }

  private func startOverIfNeeded() {
    if Defaults[.queueCyclePaste], pendingCount == 0 {
      markAll(pasted: false)
    }
  }

  private func markAll(pasted: Bool) {
    for index in items.indices {
      items[index].isPasted = pasted
    }
  }

  private func movePastedToFront() {
    items = items.filter(\.isPasted) + items.filter { !$0.isPasted }
  }

  private func refuse() {
    refusals += 1
  }

  // MARK: - Arranging

  func reverseOrder() {
    var arrangement = arrangement
    arrangement.reverse()
    items = arrangement.items
    Defaults[.queuePasteLifo] = arrangement.newestFirst
  }

  // Puts a waiting item where another waiting one is.
  func move(itemWithID sourceID: UUID, beforeItemWithID destinationID: UUID) {
    guard sourceID != destinationID,
          let sourceIndex = items.firstIndex(where: { $0.id == sourceID }),
          let destinationIndex = items.firstIndex(where: { $0.id == destinationID }),
          !items[sourceIndex].isPasted, !items[destinationIndex].isPasted else {
      return
    }

    let newOffset = destinationIndex > sourceIndex ? destinationIndex + 1 : destinationIndex
    items.move(fromOffsets: IndexSet(integer: sourceIndex), toOffset: newOffset)
  }

  func moveToEnd(itemWithID id: UUID) {
    guard let sourceIndex = items.firstIndex(where: { $0.id == id }), !items[sourceIndex].isPasted else {
      return
    }

    items.move(fromOffsets: IndexSet(integer: sourceIndex), toOffset: items.count)
  }

  // MARK: - Removing

  func remove(id: UUID) {
    items.filter { $0.id == id }.forEach(deleteStoredFiles)
    items.removeAll { $0.id == id }
  }

  func clear() {
    items.forEach(deleteStoredFiles)
    items.removeAll()
    discardRemovals()
    owedSeparatorApp = nil
  }

  func removeWithUndo(id: UUID) {
    guard let index = items.firstIndex(where: { $0.id == id }) else { return }
    let before = items[..<index].map(\.id)
    remember(.single(items.remove(at: index), before: before, newestFirst: Defaults[.queuePasteLifo]))
  }

  func clearWithUndo() {
    guard !items.isEmpty else { return }
    clearGeneration += 1
    // Keep a single copy-on-write snapshot. No per-piece predecessor lists are needed.
    remember(.all(items, newestFirst: Defaults[.queuePasteLifo]))
    items = []
    owedSeparatorApp = nil
  }

  func undoRemoval() {
    guard let removal = removals.popLast() else { return }
    if removals.isEmpty { removalExpiry?.cancel() }

    switch removal {
    case let .single(item, before, newestFirst):
      let reversed = newestFirst != Defaults[.queuePasteLifo]
      items.insert(item, at: insertionIndex(of: item, after: before, wasReversed: reversed))
    case let .all(snapshot, newestFirst):
      if newestFirst == Defaults[.queuePasteLifo] {
        items.insert(contentsOf: snapshot, at: 0)
      } else {
        items.insert(contentsOf: snapshot.prefix(while: { $0.isPasted }), at: 0)
        items.append(contentsOf: snapshot.reversed().prefix(while: { !$0.isPasted }))
      }
    }
    movePastedToFront()
    applySplit(Defaults[.queueAutoSplitText])
  }

  func discardRemovals() {
    removalExpiry?.cancel()
    removalExpiry = nil
    for removal in removals {
      switch removal {
      case let .single(item, _, _): deleteStoredFiles(item)
      case let .all(snapshot, _): snapshot.forEach(deleteStoredFiles)
      }
    }
    removals.removeAll()
  }

  private func remember(_ removal: Removal) {
    removals.append(removal)
    removalExpiry?.cancel()
    let expiry = DispatchWorkItem { [weak self] in self?.discardRemovals() }
    removalExpiry = expiry
    DispatchQueue.main.asyncAfter(deadline: .now() + Self.undoPeriod, execute: expiry)
  }

  // Next to the closest neighbour that is still here, on the other side if the order was reversed since.
  private func insertionIndex(of item: QueueItem, after before: [UUID], wasReversed: Bool) -> Int {
    let isMirrored = wasReversed && !item.isPasted
    for id in before.reversed() {
      guard let index = items.firstIndex(where: { $0.id == id }) else {
        continue
      }
      if isMirrored {
        return items[index].isPasted ? items.count : index
      }
      return index + 1
    }
    return isMirrored ? items.count : 0
  }

  private func deleteStoredFiles(_ queueItem: QueueItem) {
    guard queueItem.item !== queueItem.split?.original else { return }
    queueItem.item.contents.forEach { content in
      content.deleteStoredValueFile()
    }
  }
}

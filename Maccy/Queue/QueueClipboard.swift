import AppKit
import Defaults
import Observation
import SwiftData

@Observable
class QueueClipboard {
  static let shared = QueueClipboard()

  struct QueueItem: Identifiable, Hashable {
    let id = UUID()
    let item: HistoryItem
    var isPasted: Bool = false
    // The history item this was added from, so the history list can show its queue position.
    var sourceID: PersistentIdentifier?
  }

  private(set) var items: [QueueItem] = []
  var isModeActive: Bool = false

  func add(_ item: HistoryItem, sourceID: PersistentIdentifier? = nil) {
    items.append(QueueItem(item: item, sourceID: sourceID))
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
    let pending = items.filter { !$0.isPasted }
    guard let index = pending.firstIndex(where: { $0.sourceID == id }) else {
      return nil
    }

    return Defaults[.queuePasteLifo] ? pending.count - index : index + 1
  }

  // Adds a copy of a history item, or removes it if it's already queued. The queue owns
  // and later deletes its items' stored files, so it never holds the history's own item.
  func toggle(_ historyItem: HistoryItem) {
    let id = historyItem.persistentModelID
    if let existing = items.first(where: { $0.sourceID == id }) {
      remove(id: existing.id)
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
    guard Defaults[.queueAutoSplitText] else {
      add(item)
      return
    }

    let splitItems = QueueTextSplitter.split(item: item)
    guard splitItems.count > 1 else {
      add(item)
      return
    }

    item.contents.forEach { content in
      content.deleteStoredValueFile()
    }

    splitItems.forEach { splitText in
      let queueItem = HistoryItem(contents: [
        HistoryItemContent(
          type: NSPasteboard.PasteboardType.string.rawValue,
          value: Data(splitText.utf8)
        )
      ])
      queueItem.application = item.application
      queueItem.title = queueItem.generateTitle()
      add(queueItem)
    }
  }

  func nextToPaste() -> HistoryItem? {
    let useLifo = Defaults[.queuePasteLifo]

    // Choose index depending on FIFO / LIFO preference
    if let index = (useLifo ? items.lastIndex(where: { !$0.isPasted }) : items.firstIndex(where: { !$0.isPasted })) {
      items[index].isPasted = true

      // If this was the last item and cycle is on, reset immediately for visual feedback
      if Defaults[.queueCyclePaste] && items.allSatisfy({ $0.isPasted }) {
        for i in 0..<items.count {
          items[i].isPasted = false
        }
      }

      return items[index].item
    } else if Defaults[.queueCyclePaste] && !items.isEmpty {
      // It handles pasting when they were already all dimmed.
      // Reset and pick newest or oldest depending on LIFO setting.
      for i in 0..<items.count {
        items[i].isPasted = false
      }
      let chosenIndex = useLifo ? (items.count - 1) : 0
      items[chosenIndex].isPasted = true
      return items[chosenIndex].item
    }
    return nil
  }

  func remove(id: UUID) {
    let removedItems = items.filter { $0.id == id }
    removedItems.forEach(cleanup)
    items.removeAll(where: { $0.id == id })
  }

  func move(from source: IndexSet, to destination: Int) {
    items.move(fromOffsets: source, toOffset: destination)
  }

  func move(itemWithID sourceID: UUID, beforeItemWithID destinationID: UUID) {
    guard sourceID != destinationID,
          let sourceIndex = items.firstIndex(where: { $0.id == sourceID }),
          let destinationIndex = items.firstIndex(where: { $0.id == destinationID }) else {
      return
    }

    let newOffset = destinationIndex > sourceIndex ? destinationIndex + 1 : destinationIndex
    items.move(fromOffsets: IndexSet(integer: sourceIndex), toOffset: newOffset)
  }

  func moveToEnd(itemWithID id: UUID) {
    guard let sourceIndex = items.firstIndex(where: { $0.id == id }) else {
      return
    }

    items.move(fromOffsets: IndexSet(integer: sourceIndex), toOffset: items.count)
  }

  func clear() {
    items.forEach(cleanup)
    items.removeAll()
  }

  private func cleanup(_ queueItem: QueueItem) {
    queueItem.item.contents.forEach { content in
      content.deleteStoredValueFile()
    }
  }
}

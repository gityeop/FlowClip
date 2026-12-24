import Foundation

// A queue and the settings that decide what comes out of it. The window draws this value,
// so hovering a control can draw the result of pressing it without touching the queue.
struct QueueArrangement: Equatable {
  // Paste order: items already pasted come first, then the ones still waiting.
  var items: [QueueClipboard.QueueItem]
  var newestFirst: Bool
  var repeats: Bool
  var separator: String

  var next: QueueClipboard.QueueItem? { items.first { !$0.isPasted } }

  // The item that comes around again after the last one.
  var returning: QueueClipboard.QueueItem? { repeats && next != nil ? items.first : nil }

  // What "paste all" pastes. Images have no text, so they stay behind.
  var bulk: [QueueClipboard.QueueItem] { items.filter { !$0.isPasted && $0.content.hasText } }

  // The last item gets no separator unless something follows it.
  func isFollowedBySeparator(at index: Int) -> Bool {
    !separator.isEmpty && (index < items.count - 1 || repeats)
  }

  mutating func reverse() {
    newestFirst.toggle()
    items = items.filter(\.isPasted) + items.filter { !$0.isPasted }.reversed()
  }
}

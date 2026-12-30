import Foundation
import Observation

// What the pointer is doing in the queue window. Coordinates are the window's, top left origin.
@Observable
final class QueueWindowModel {
  enum Control: Hashable {
    case close
    case autoSplit
    case clear
    case undo
    case separator(QueueSeparatorChoice)
    case order
    case repeats
    case pasteAll
  }

  // After a removal the button stays under the pointer, even if the next piece ends up
  // elsewhere, so clicking again keeps removing.
  struct Hold: Equatable {
    let pointer: CGPoint
    let removeButton: CGPoint
  }

  struct Drag: Equatable {
    let item: UUID
    // Where inside the piece it was picked up.
    let grip: CGSize
    var origin: CGPoint
    var isSettling = false
  }

  static let removeButtonSize: CGFloat = 18
  static let removeButtonReach: CGFloat = 34

  private static let holdDistance: CGFloat = 4

  var maximumHeight: CGFloat = 0
  var scrollOffset: CGFloat = 0
  var drag: Drag?

  private(set) var isPointerInside = false
  private(set) var hoveredItem: UUID?
  private(set) var hoveredControl: Control?
  private(set) var hold: Hold?
  // A pressed control shows its result, not the preview of pressing it again.
  private var pressedControl: Control?

  @ObservationIgnored private var pointer: CGPoint?
  @ObservationIgnored var controlFrames: [Control: CGRect] = [:]

  var previewedControl: Control? {
    drag == nil && hoveredControl != pressedControl ? hoveredControl : nil
  }

  // The queue as it would be if the control under the pointer were pressed.
  func shown(_ arrangement: QueueArrangement) -> QueueArrangement {
    var shown = arrangement
    switch previewedControl {
    case .order: shown.reverse()
    case .repeats: shown.repeats.toggle()
    case .separator(let choice) where choice != QueueSeparatorChoice(arrangement.separator):
      shown.separator = choice.value
    default: break
    }
    return shown
  }

  func pointerMoved(to point: CGPoint?, in flow: QueueFlow) {
    pointer = point
    set(\.isPointerInside, point != nil)

    let control = point.flatMap { point in controlFrames.first { $0.value.contains(point) }?.key }
    if control != hoveredControl {
      hoveredControl = control
      pressedControl = nil
    }

    guard let point, drag == nil else {
      hold = nil
      set(\.hoveredItem, nil)
      return
    }

    if let hold {
      guard hypot(point.x - hold.pointer.x, point.y - hold.pointer.y) >= Self.holdDistance else {
        return
      }
      self.hold = nil
    } else if let button = removeButtonCenter(in: flow), Self.removeButtonFrame(button).contains(point) {
      return
    }

    let isOverPieces = control == nil
      && point.y >= QueueFlow.headerHeight && point.y < QueueFlow.headerHeight + flow.viewportHeight
    set(\.hoveredItem, isOverPieces ? flow.piece(at: contentPoint(point))?.id : nil)
  }

  func pressed(_ control: Control) {
    pressedControl = control
  }

  // Call with the flow the removed item was still part of.
  func removed(_ id: UUID, from flow: QueueFlow) {
    guard let pointer, let button = removeButtonCenter(in: flow) else {
      return
    }
    let waiting = flow.pieces.map(\.item).filter { !$0.isPasted || $0.id == id }
    guard let index = waiting.firstIndex(where: { $0.id == id }), waiting.count > 1, !waiting[index].isPasted else {
      hoveredItem = nil
      hold = nil
      return
    }
    hoveredItem = waiting[index + 1 < waiting.count ? index + 1 : index - 1].id
    hold = Hold(pointer: pointer, removeButton: button)
  }

  func removeButtonCenter(in flow: QueueFlow) -> CGPoint? {
    if let hold {
      return hold.removeButton
    }
    guard drag == nil, let hoveredItem, let frame = flow.frame(of: hoveredItem) else {
      return nil
    }
    let top = frame.minY - scrollOffset
    guard top > -12, top < flow.viewportHeight - 8 else {
      return nil
    }
    return CGPoint(x: frame.minX - 4, y: QueueFlow.headerHeight + top)
  }

  // The part that takes clicks. Pushed inward at the window's edge to keep its full width.
  static func removeButtonFrame(_ center: CGPoint) -> CGRect {
    CGRect(
      x: max(0, center.x - removeButtonReach / 2),
      y: center.y - removeButtonReach / 2,
      width: removeButtonReach,
      height: removeButtonReach
    )
  }

  func contentPoint(_ point: CGPoint) -> CGPoint {
    CGPoint(x: point.x, y: point.y - QueueFlow.headerHeight + scrollOffset)
  }

  func reset() {
    isPointerInside = false
    hoveredItem = nil
    hoveredControl = nil
    pressedControl = nil
    hold = nil
    drag = nil
    pointer = nil
  }

  private func set<Value: Equatable>(_ keyPath: ReferenceWritableKeyPath<QueueWindowModel, Value>, _ value: Value) {
    if self[keyPath: keyPath] != value {
      self[keyPath: keyPath] = value
    }
  }
}

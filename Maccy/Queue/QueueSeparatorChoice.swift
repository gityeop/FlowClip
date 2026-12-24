import Defaults
import Foundation

// One segment of the separator control. Worked out from the text that will really be pasted,
// so the control can't claim something else is selected.
enum QueueSeparatorChoice: Hashable {
  case comma
  case space
  case tab
  case newline
  case none
  case custom

  static let builtIn: [Self] = [.comma, .space, .tab, .newline, .none]

  init(_ value: String) {
    switch value {
    case "": self = .none
    case ",", ", ": self = .comma
    case " ": self = .space
    case "\t": self = .tab
    case "\n": self = .newline
    default: self = .custom
    }
  }

  // The separator typed in Settings, unless one of the built-in segments already stands for it.
  static var customValue: String? {
    let value = QueueSeparator.custom.value ?? ""
    return Self(value) == .custom ? value : nil
  }

  private var setting: QueueSeparator {
    switch self {
    // A comma typed in Settings without a space stays without one.
    case .comma: QueueSeparator.custom.value == "," ? .custom : .comma
    case .space: .space
    case .tab: .tab
    case .newline: .newline
    case .none: .none
    case .custom: .custom
    }
  }

  var value: String { setting.value ?? "" }

  func select() {
    // Keep "," and ", " apart: pressing the selected segment changes nothing.
    guard Self(QueueSeparator.currentValue) != self else {
      return
    }
    Defaults[.queueSeparator] = setting
  }

  var name: String {
    switch self {
    case .comma: FlowClipStrings.queueSeparatorComma
    case .space: FlowClipStrings.queueSeparatorSpace
    case .tab: FlowClipStrings.queueSeparatorTab
    case .newline: FlowClipStrings.queueSeparatorNewline
    case .none: FlowClipStrings.queueSeparatorNone
    case .custom: QueueSeparator.visiblePreview(for: value, maxLength: 40)
    }
  }
}

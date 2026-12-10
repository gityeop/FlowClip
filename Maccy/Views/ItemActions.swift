import AppKit
import Defaults
import KeyboardShortcuts

// Everything you can do with a history item, shared by the action panel (⌘K / →)
// and the right-click menu so both always offer the same actions.
enum ItemAction: Identifiable {
  case copy
  case paste
  case pasteWithoutFormatting
  case toggleQueue
  case togglePin
  case revealInFinder
  case delete

  static let addToQueueShortcut = "⌥Q"

  var id: Self { self }

  static func available(for item: HistoryItemDecorator) -> [ItemAction] {
    var actions: [ItemAction] = [.copy, .paste, .pasteWithoutFormatting, .toggleQueue, .togglePin]
    if !item.item.fileURLs.isEmpty {
      actions.append(.revealInFinder)
    }
    actions.append(.delete)
    return actions
  }

  var isDestructive: Bool { self == .delete }

  func title(for item: HistoryItemDecorator) -> String {
    switch self {
    case .copy:
      return FlowClipStrings.actionCopy
    case .paste:
      return FlowClipStrings.actionPaste
    case .pasteWithoutFormatting:
      return FlowClipStrings.actionPasteWithoutFormatting
    case .toggleQueue:
      return QueueClipboard.shared.contains(item.item)
        ? FlowClipStrings.actionRemoveFromQueue
        : FlowClipStrings.actionAddToQueue
    case .togglePin:
      return item.isPinned ? FlowClipStrings.actionUnpin : FlowClipStrings.actionPin
    case .revealInFinder:
      return FlowClipStrings.actionRevealInFinder
    case .delete:
      return FlowClipStrings.actionDelete
    }
  }

  // Short enough for the preview footer, where the full title gets truncated.
  func shortTitle(for item: HistoryItemDecorator) -> String {
    self == .pasteWithoutFormatting ? FlowClipStrings.actionPasteWithoutFormattingShort : title(for: item)
  }

  func systemImage(for item: HistoryItemDecorator) -> String {
    switch self {
    case .copy:
      return "doc.on.doc"
    case .paste:
      return "doc.on.clipboard"
    case .pasteWithoutFormatting:
      return "textformat"
    case .toggleQueue:
      return QueueClipboard.shared.contains(item.item) ? "tray.and.arrow.up" : "tray.and.arrow.down"
    case .togglePin:
      return item.isPinned ? "pin.slash" : "pin"
    case .revealInFinder:
      return "folder"
    case .delete:
      return "trash"
    }
  }

  @MainActor
  var shortcut: String? {
    switch self {
    case .copy, .paste, .pasteWithoutFormatting:
      guard let historyAction else { return nil }
      if historyAction == Self.enterAction {
        return "↵"
      }
      let flags = historyAction.modifierFlags
      return flags.isEmpty ? nil : flags.description + "↵"
    case .toggleQueue:
      return Self.addToQueueShortcut
    case .togglePin:
      return KeyboardShortcuts.Shortcut(name: .pin)?.description
    case .delete:
      return KeyboardShortcuts.Shortcut(name: .delete)?.description
    case .revealInFinder:
      return nil
    }
  }

  // The action a plain Return performs, which depends on the paste settings.
  static var enterAction: HistoryItemAction {
    guard Defaults[.pasteByDefault] else {
      return .copy
    }
    return Defaults[.removeFormattingByDefault] ? .pasteWithoutFormatting : .paste
  }

  private var historyAction: HistoryItemAction? {
    switch self {
    case .copy:
      return .copy
    case .paste:
      return .paste
    case .pasteWithoutFormatting:
      return .pasteWithoutFormatting
    default:
      return nil
    }
  }

  @MainActor
  func perform(on item: HistoryItemDecorator, appState: AppState = .shared) {
    appState.closeActionPanel()

    switch self {
    case .copy, .paste, .pasteWithoutFormatting:
      if let historyAction {
        appState.history.perform(historyAction, on: item)
      }
    case .toggleQueue:
      QueueClipboard.shared.toggle(item.item)
      if QueueClipboard.shared.contains(item.item) {
        appState.appDelegate?.openQueuePanelIfNeeded()
      }
    case .togglePin:
      appState.history.togglePin(item)
    case .revealInFinder:
      let urls = item.item.fileURLs
      appState.popup.close()
      NSWorkspace.shared.activateFileViewerSelecting(urls)
    case .delete:
      if appState.history.selectedItem == item {
        appState.highlightNext()
      }
      appState.history.delete(item)
    }
  }
}

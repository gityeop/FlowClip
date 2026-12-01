import Sauce
import SwiftUI

struct KeyHandlingView<Content: View>: View {
  @Binding var searchQuery: String
  @FocusState.Binding var searchFocused: Bool
  @ViewBuilder let content: () -> Content

  @Environment(AppState.self) private var appState

  var body: some View {
    content()
      .onKeyPress { _ in
        // Unfortunately, key presses don't allow access to
        // key code and don't properly work with multiple inputs,
        // so pressing ⌘, on non-English layout doesn't open
        // preferences. Stick to NSEvent to fix this behavior.

        if searchFocused {
          // Ignore input when candidate window is open
          // https://stackoverflow.com/questions/73677444/how-to-detect-the-candidate-window-when-using-japanese-keyboard
          if let inputClient = NSApp.keyWindow?.firstResponder as? NSTextInputClient,
             inputClient.hasMarkedText() {
            return .ignored
          }
        }

        let chord = KeyChord(NSApp.currentEvent)

        if let item = appState.actionPanelItem {
          return handleActionPanel(chord, item: item)
        }

        switch chord {
        case .openActions:
          appState.openActionPanel()
          return .handled
        case .moveRight:
          // → only opens actions when it can't move the cursor in the search field.
          guard searchQuery.isEmpty, appState.history.selectedItem != nil else {
            return .ignored
          }
          appState.openActionPanel()
          return .handled
        case .moveLeft:
          return .ignored
        case .addToQueue:
          if let item = appState.history.selectedItem {
            ItemAction.toggleQueue.perform(on: item)
          }
          return .handled
        case .clearHistory:
          if let item = appState.footer.items.first(where: { $0.title == "clear" }),
             item.confirmation != nil,
             let suppressConfirmation = item.suppressConfirmation {
            if suppressConfirmation.wrappedValue {
              item.action()
            } else {
              item.showConfirmation = true
            }
            return .handled
          } else {
            return .ignored
          }
        case .clearHistoryAll:
          if let item = appState.footer.items.first(where: { $0.title == "clear_all" }),
             item.confirmation != nil,
             let suppressConfirmation = item.suppressConfirmation {
            if suppressConfirmation.wrappedValue {
              item.action()
            } else {
              item.showConfirmation = true
            }
            return .handled
          } else {
            return .ignored
          }
        case .clearSearch:
          searchQuery = ""
          return .handled
        case .deleteCurrentItem:
          if let item = appState.history.selectedItem {
            appState.highlightNext()
            appState.history.delete(item)
          }
          return .handled
        case .deleteOneCharFromSearch:
          // Keep an IME's delete + insert batch in the focused text editor.
          // Updating the binding here can leave its field editor one render behind.
          if searchFocused {
            return .ignored
          }
          searchFocused = true
          _ = searchQuery.popLast()
          return .handled
        case .deleteLastWordFromSearch:
          searchFocused = true
          let newQuery = searchQuery.split(separator: " ").dropLast().joined(separator: " ")
          if newQuery.isEmpty {
            searchQuery = ""
          } else {
            searchQuery = "\(newQuery) "
          }

          return .handled
        case .moveToNext:
          guard NSApp.characterPickerWindow == nil else {
            return .ignored
          }

          appState.highlightNext()
          return .handled
        case .moveToLast:
          guard NSApp.characterPickerWindow == nil else {
            return .ignored
          }

          appState.highlightLast()
          return .handled
        case .moveToPrevious:
          guard NSApp.characterPickerWindow == nil else {
            return .ignored
          }

          appState.highlightPrevious()
          return .handled
        case .moveToFirst:
          guard NSApp.characterPickerWindow == nil else {
            return .ignored
          }

          appState.highlightFirst()
          return .handled
        case .openPreferences:
          appState.openPreferences()
          return .handled
        case .pinOrUnpin:
          appState.history.togglePin(appState.history.selectedItem)
          return .handled
        case .selectCurrentItem:
          appState.select()
          return .handled
        case .close:
          appState.popup.close()
          return .handled
        default:
          ()
        }

        if let item = appState.history.pressedShortcutItem {
          appState.selection = item.id
          Task {
            try? await Task.sleep(for: .milliseconds(50))
            appState.history.select(item)
          }
          return .handled
        }

        return .ignored
      }
  }

  // swiftlint:disable:next cyclomatic_complexity
  private func handleActionPanel(_ chord: KeyChord, item: HistoryItemDecorator) -> KeyPress.Result {
    let actions = ItemAction.available(for: item)
    let lastIndex = max(actions.count - 1, 0)

    switch chord {
    case .moveToNext:
      appState.actionPanelSelection = min(appState.actionPanelSelection + 1, lastIndex)
    case .moveToPrevious:
      appState.actionPanelSelection = max(appState.actionPanelSelection - 1, 0)
    case .moveToFirst:
      appState.actionPanelSelection = 0
    case .moveToLast:
      appState.actionPanelSelection = lastIndex
    case .selectCurrentItem:
      if actions.indices.contains(appState.actionPanelSelection) {
        actions[appState.actionPanelSelection].perform(on: item)
      }
    case .pinOrUnpin:
      ItemAction.togglePin.perform(on: item)
    case .deleteCurrentItem:
      ItemAction.delete.perform(on: item)
    case .addToQueue:
      ItemAction.toggleQueue.perform(on: item)
    case .close, .moveLeft, .openActions:
      appState.closeActionPanel()
    default:
      // Keep typing from reaching the search field while the panel is open.
      break
    }

    return .handled
  }
}

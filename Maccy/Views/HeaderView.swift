import Defaults
import SwiftUI

struct HeaderView: View {
  @FocusState.Binding var searchFocused: Bool
  @Binding var searchQuery: String

  @Environment(AppState.self) private var appState
  @Environment(\.scenePhase) private var scenePhase

  @Default(.showTitle) private var showTitle

  private var queue: QueueClipboard { QueueClipboard.shared }

  var body: some View {
    HStack {
      if showTitle {
        Text("FlowClip")
          .foregroundStyle(.secondary)
      }

      SearchFieldView(placeholder: "search_placeholder", query: $searchQuery)
        .focused($searchFocused)
        .frame(maxWidth: .infinity)
        .onChange(of: scenePhase) {
          if scenePhase == .background && !searchQuery.isEmpty {
            searchQuery = ""
          }
        }
        // Only reliable way to disable the cursor. allowsHitTesting() does not work
        .offset(y: appState.searchVisible ? 0 : -Popup.itemHeight)

      if queue.pendingCount > 0 || queue.isModeActive {
        Button {
          appState.appDelegate?.toggleQueuePanel()
        } label: {
          HStack(spacing: 3) {
            Image(systemName: "tray.full")
            Text(verbatim: String(queue.pendingCount))
              .monospacedDigit()
          }
          .font(.caption.weight(.medium))
          .foregroundStyle(Color.accentColor)
          .padding(.horizontal, 7)
          .frame(height: 21)
          .background(Capsule().fill(Color.accentColor.opacity(queue.isModeActive ? 0.22 : 0.12)))
          .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .help(FlowClipStrings.queueChipHelp)
        .offset(y: appState.searchVisible ? 0 : -Popup.itemHeight)
      }
    }
    .frame(height: appState.searchVisible ? Popup.itemHeight + 3 : 0)
    .opacity(appState.searchVisible ? 1 : 0)
    .padding(.horizontal, 10)
    // 2px is needed to prevent items from showing behind top pinned items during scrolling
    // https://github.com/p0deje/Maccy/issues/832
    .padding(.bottom, appState.searchVisible ? 5 : 2)
    .background {
      GeometryReader { geo in
        Color.clear
          .task(id: geo.size.height) {
            appState.popup.headerHeight = geo.size.height
          }
      }
    }
  }
}

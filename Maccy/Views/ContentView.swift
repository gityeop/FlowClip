import Defaults
import SwiftData
import SwiftUI

struct ContentView: View {
  @State private var appState = AppState.shared
  @State private var modifierFlags = ModifierFlags()
  @State private var scenePhase: ScenePhase = .background

  @FocusState private var searchFocused: Bool

  @Default(.showPreviewPanel) private var showPreviewPanel

  var body: some View {
    ZStack {
      if usesLightMockupBackground {
        Color(nsColor: .windowBackgroundColor)
          .opacity(0.92)
      } else {
        VisualEffectView()
      }

      GeometryReader { geometry in
        KeyHandlingView(searchQuery: $appState.history.searchQuery, searchFocused: $searchFocused) {
          Group {
            if showPreviewPanel {
              // The window is widened by the preview column on open, so the list keeps its saved width.
              HStack(spacing: 0) {
                mainColumn
                Divider()
                  .padding(.vertical, 6)
                PreviewPanelView()
                  .frame(width: previewColumnWidth(windowWidth: geometry.size.width))
              }
            } else {
              mainColumn
            }
          }
          .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
          .padding(.vertical, Popup.verticalPadding)
          .padding(.horizontal, Popup.horizontalPadding)
          .overlay {
            if let item = appState.actionPanelItem {
              ActionPanelView(item: item)
            }
          }
          .animation(.easeOut(duration: 0.12), value: appState.actionPanelItem?.id)
        }
      }
      .onAppear {
        searchFocused = true
      }
      .onMouseMove {
        appState.isKeyboardNavigating = false
      }
      .task {
        try? await appState.history.load()
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    .environment(appState)
    .environment(modifierFlags)
    .environment(\.scenePhase, scenePhase)
    // FloatingPanel is not a scene, so let's implement custom scenePhase..
    .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) {
      if let window = $0.object as? NSWindow,
         let bundleIdentifier = Bundle.main.bundleIdentifier,
         window.identifier == NSUserInterfaceItemIdentifier(bundleIdentifier) {
        scenePhase = .active
      }
    }
    .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) {
      if let window = $0.object as? NSWindow,
         let bundleIdentifier = Bundle.main.bundleIdentifier,
         window.identifier == NSUserInterfaceItemIdentifier(bundleIdentifier) {
        scenePhase = .background
      }
    }
    .onReceive(NotificationCenter.default.publisher(for: NSPopover.willShowNotification)) {
      if let popover = $0.object as? NSPopover {
        // Prevent NSPopover from showing close animation when
        // quickly toggling FloatingPanel while popover is visible.
        popover.animates = false
        // Prevent NSPopover from becoming first responder.
        popover.behavior = .semitransient
      }
    }
  }

  private var mainColumn: some View {
    VStack(alignment: .leading, spacing: 0) {
      HeaderView(
        searchFocused: $searchFocused,
        searchQuery: $appState.history.searchQuery
      )

      HistoryListView(
        searchQuery: $appState.history.searchQuery,
        searchFocused: $searchFocused
      )

      FooterView(footer: appState.footer)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
  }

  // Fits a popup opened before the setting was turned on by giving the preview at most half of it.
  private func previewColumnWidth(windowWidth: CGFloat) -> CGFloat {
    min(Popup.previewColumnWidth - Popup.horizontalPadding, windowWidth / 2)
  }

  private var usesLightMockupBackground: Bool {
    #if DEBUG
    CommandLine.arguments.contains("mockup-light-ui")
    #else
    false
    #endif
  }
}

#Preview {
  ContentView()
    .environment(\.locale, .init(identifier: "en"))
    .modelContainer(Storage.shared.container)
}

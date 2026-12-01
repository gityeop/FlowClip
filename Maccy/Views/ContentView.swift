import Defaults
import SwiftData
import SwiftUI

private enum PreviewPanelLayout: Equatable {
  case hidden
  case side(listWidth: CGFloat)
  case bottom(height: CGFloat)

  static let sideMinimumWidth: CGFloat = 640
  static let bottomHeight: CGFloat = 150
  static let bottomMinimumWindowHeight: CGFloat = 380

  init(size: CGSize, enabled: Bool) {
    guard enabled else {
      self = .hidden
      return
    }

    if size.width >= Self.sideMinimumWidth {
      self = .side(listWidth: min(max(300, size.width * 0.45), 460))
    } else if size.height >= Self.bottomMinimumWindowHeight {
      self = .bottom(height: Self.bottomHeight)
    } else {
      self = .hidden
    }
  }

  var bottomPanelHeight: CGFloat {
    if case .bottom(let height) = self {
      return height
    }
    return 0
  }
}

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
        let layout = PreviewPanelLayout(size: geometry.size, enabled: showPreviewPanel)

        KeyHandlingView(searchQuery: $appState.history.searchQuery, searchFocused: $searchFocused) {
          Group {
            switch layout {
            case .side(let listWidth):
              HStack(spacing: 0) {
                mainColumn
                  .frame(width: listWidth)
                Divider()
                  .padding(.vertical, 6)
                PreviewPanelView()
              }
            case .bottom(let height):
              VStack(spacing: 0) {
                mainColumn
                Divider()
                  .padding(.horizontal, 10)
                PreviewPanelView()
                  .frame(height: height)
              }
            case .hidden:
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
        .task(id: layout.bottomPanelHeight) {
          appState.popup.previewPanelHeight = layout.bottomPanelHeight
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

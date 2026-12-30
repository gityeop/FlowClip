import Defaults
import SwiftUI

// An NSPanel subclass that implements floating panel traits.
// https://stackoverflow.com/questions/46023769/how-to-show-a-window-without-stealing-focus-on-macos
class CustomHostingView<Content: View>: NSHostingView<Content> {
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
    return true
  }
}

class FloatingPanel<Content: View>: NSPanel, NSWindowDelegate {
  private let rootView: Content
  private let hostingSizingOptions: NSHostingSizingOptions?
  private var didObserveUserLiveResize = false
  private var currentPopupPosition: PopupPosition?
  private var isProgrammaticallyResizing = false
  var isPresented: Bool = false
  var statusBarButton: NSStatusBarButton?
  var closeOnResignKey: Bool = true
  // Width added beside the persisted size, e.g. the preview column of the history popup.
  // The persisted size keeps meaning the list part only.
  var extraWidthProvider: (() -> CGFloat)?
  private var appliedExtraWidth: CGFloat = 0
  let onClose: () -> Void
  let onEndLiveResize: (() -> Void)?
  let sizePersistenceKey: Defaults.Key<NSSize>
  let positionPersistenceKey: Defaults.Key<NSPoint>

  var isMovableExternally: Bool = false

  override var isMovable: Bool {
    get {
      if isMovableExternally {
        return true
      }
      return (currentPopupPosition ?? Defaults[.popupPosition]) != .statusItem
    }
    set {}
  }

  init(
    contentRect: NSRect,
    identifier: String = "",
    statusBarButton: NSStatusBarButton? = nil,
    sizePersistenceKey: Defaults.Key<NSSize> = .windowSize,
    positionPersistenceKey: Defaults.Key<NSPoint> = .windowPosition,
    hostingSizingOptions: NSHostingSizingOptions? = nil,
    onClose: @escaping () -> Void,
    onEndLiveResize: (() -> Void)? = nil,
    view: () -> Content
  ) {
    self.rootView = view()
    self.hostingSizingOptions = hostingSizingOptions
    self.onClose = onClose
    self.onEndLiveResize = onEndLiveResize
    self.sizePersistenceKey = sizePersistenceKey
    self.positionPersistenceKey = positionPersistenceKey

    super.init(
        contentRect: contentRect,
        styleMask: [.titled, .nonactivatingPanel, .resizable, .closable, .fullSizeContentView],
        backing: .buffered,
        defer: false
    )
    ignoresMouseEvents = false

    self.statusBarButton = statusBarButton
    self.identifier = NSUserInterfaceItemIdentifier(identifier)

    Defaults[sizePersistenceKey] = contentRect.size
    delegate = self

    animationBehavior = .none
    isFloatingPanel = true
    level = .statusBar
    collectionBehavior = [.auxiliary, .stationary, .moveToActiveSpace, .fullScreenAuxiliary]
    titleVisibility = .hidden
    titlebarAppearsTransparent = true
    isMovableByWindowBackground = true
    hidesOnDeactivate = false
    backgroundColor = .clear
    titlebarSeparatorStyle = .none

    suppressStandardWindowButtons()
    installContent()
  }

  private func installContent() {
    let hostingView = CustomHostingView(
      rootView: rootView
        // The safe area is ignored because the title bar still interferes with the geometry
        .ignoresSafeArea()
    )
    if let hostingSizingOptions {
      hostingView.sizingOptions = hostingSizingOptions
    }
    contentView = hostingView
    contentView?.layer?.cornerRadius = Popup.cornerRadius + Popup.horizontalPadding
  }

  func toggle(height: CGFloat, at popupPosition: PopupPosition = Defaults[.popupPosition]) {
    if isPresented {
      close()
    } else {
      open(height: height, at: popupPosition)
    }
  }

  func open(height: CGFloat, at popupPosition: PopupPosition = Defaults[.popupPosition], makeKey: Bool = true) {
    if contentView == nil {
      installContent()
      // Mount the view before the panel becomes key, or its search field misses the focus.
      contentView?.layoutSubtreeIfNeeded()
    }
    currentPopupPosition = popupPosition
    appliedExtraWidth = extraWidthProvider?() ?? 0
    if extraWidthProvider != nil {
      contentMinSize.width = appliedExtraWidth + Self.minimumPersistedWidth
    }
    let savedSize = Defaults[sizePersistenceKey]
    isProgrammaticallyResizing = true
    setContentSize(NSSize(width: savedSize.width + appliedExtraWidth, height: min(height, savedSize.height)))
    let origin = popupPosition.origin(
      size: frame.size,
      statusBarButton: statusBarButton,
      positionPersistenceKey: positionPersistenceKey
    )
    setFrameOrigin(originKeptOnScreen(origin, size: frame.size))
    isProgrammaticallyResizing = false
    orderFrontRegardless()
    if makeKey {
      self.makeKey()
    }
    isPresented = true

    if popupPosition == .statusItem {
      DispatchQueue.main.async {
        self.statusBarButton?.isHighlighted = true
      }
    }
  }

  func verticallyResize(to newHeight: CGFloat) {
    let currentContentSize = contentRect(forFrameRect: frame).size
    var newContentSize = currentContentSize
    newContentSize.height = min(newHeight, Defaults[sizePersistenceKey].height)
    guard newContentSize != currentContentSize else { return }

    isProgrammaticallyResizing = true
    setContentSize(newContentSize)
    DispatchQueue.main.async {
      self.isProgrammaticallyResizing = false
    }
  }

  func saveWindowPosition() {
    if let screenFrame = screen?.visibleFrame {
      let anchorX = frame.minX + frame.width / 2 - screenFrame.minX
      let anchorY = frame.maxY - screenFrame.minY
      Defaults[positionPersistenceKey] = NSPoint(x: anchorX / screenFrame.width, y: anchorY / screenFrame.height)
    }
  }

  func saveWindowFrame(frame: NSRect) {
    Defaults[sizePersistenceKey] = NSSize(
      width: max(frame.width - appliedExtraWidth, Self.minimumPersistedWidth),
      height: frame.height
    )
    saveWindowPosition()
  }

  func windowWillResize(_ sender: NSWindow, to frameSize: NSSize) -> NSSize {
    if inLiveResize {
      didObserveUserLiveResize = true
      saveWindowFrame(frame: NSRect(origin: frame.origin, size: frameSize))
    }

    return frameSize
  }

  func windowDidMove(_ notification: Notification) {
    guard !isProgrammaticallyResizing else { return }
    saveWindowPosition()
  }

  func windowDidEndLiveResize(_ notification: Notification) {
    if didObserveUserLiveResize {
      saveWindowFrame(frame: frame)
    }
    didObserveUserLiveResize = false
    onEndLiveResize?()
  }

  // Close automatically when out of focus, e.g. outside click.
  override func resignKey() {
    super.resignKey()
    // Don't hide if confirmation is shown.
    if closeOnResignKey && NSApp.alertWindow == nil {
      close()
    }
  }

  override func close() {
    super.close()
    isPresented = false
    currentPopupPosition = nil
    statusBarButton?.isHighlighted = false
    onClose()
  }

  // Allow text inputs inside the panel can receive focus
  override var canBecomeKey: Bool {
    return true
  }

  override func sendEvent(_ event: NSEvent) {
    // An IME can enqueue deletion and replacement without a SwiftUI render in between.
    // Apply deletion to the same native editor that will receive the replacement.
    if case .deleteOneCharFromSearch = KeyChord(event), let editor = firstResponder as? NSTextView {
      editor.deleteBackward(nil)
      return
    }
    switch event.type {
    case .leftMouseDown, .rightMouseDown, .otherMouseDown:
      // Ensure the first click is delivered to controls even when the panel is not key.
      if !isKeyWindow {
        makeKey()
      }
    default:
      break
    }

    super.sendEvent(event)
  }

  private static var minimumPersistedWidth: CGFloat { 200 }

  // Shifts a frame that would cross the visible frame of its screen back inside it.
  private func originKeptOnScreen(_ origin: NSPoint, size: NSSize) -> NSPoint {
    let frame = NSRect(origin: origin, size: size)
    let screen = NSScreen.screens.first { $0.frame.contains(NSPoint(x: frame.minX, y: frame.maxY)) }
    guard let visibleFrame = (screen ?? NSScreen.main)?.visibleFrame else {
      return origin
    }

    var result = origin
    if frame.maxX > visibleFrame.maxX {
      result.x = visibleFrame.maxX - size.width
    }
    result.x = max(result.x, visibleFrame.minX)
    if frame.minY < visibleFrame.minY {
      result.y = visibleFrame.minY
    }
    return result
  }

  private func suppressStandardWindowButtons() {
    // Keep the titled frame for resize hit-testing, but do not expose traffic lights.
    for buttonType in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
      guard let button = standardWindowButton(buttonType) else {
        continue
      }

      button.isHidden = true
      button.isEnabled = false
      button.alphaValue = 0
    }
  }

  @objc var accessibilityCloseButton: Any? {
    get { nil }
    set {}
  }

  @objc var accessibilityZoomButton: Any? {
    get { nil }
    set {}
  }

  @objc var accessibilityMinimizeButton: Any? {
    get { nil }
    set {}
  }

  @objc var accessibilityFullScreenButton: Any? {
    get { nil }
    set {}
  }
}

import AppKit
import Defaults
import SwiftUI

// As tall as its content, up to the saved height. The top edge stays where it is, so the
// controls never move away from the pointer.
final class QueuePanel: FloatingPanel<QueueContentView> {
  private struct Resize {
    let start: CGFloat
    let end: CGFloat
    let startTime: CFTimeInterval
    let link: CADisplayLink
  }

  static let minimumWidth = Defaults.Keys.queueWindowSize.defaultValue.width
  private static let minimumHeight: CGFloat = 150

  private let model: QueueWindowModel
  private var heightBeforeLiveResize: CGFloat?
  // Where the user dragged the edge to, even if there wasn't enough content to follow it.
  private var requestedHeight: CGFloat?
  private var resize: Resize?
  // Growing and shrinking moves the window's origin, which isn't the user moving it.
  private var isSettingHeight = false

  init(statusBarButton: NSStatusBarButton?, onClose: @escaping () -> Void) {
    let model = QueueWindowModel()
    self.model = model
    weak var panel: QueuePanel?

    super.init(
      contentRect: NSRect(origin: .zero, size: Defaults[.queueWindowSize]),
      identifier: (Bundle.main.bundleIdentifier ?? "org.p0deje.Maccy") + ".queue",
      statusBarButton: statusBarButton,
      sizePersistenceKey: .queueWindowSize,
      positionPersistenceKey: .queueWindowPosition,
      hostingSizingOptions: [],
      onClose: {
        model.reset()
        onClose()
      }
    ) {
      QueueContentView(model: model) { height in
        panel?.fit(height: height, animated: true)
      }
    }
    panel = self

    title = FlowClipStrings.queue // Not shown, but read by VoiceOver
    level = .floating // Ensure it's always on top
    isMovableByWindowBackground = false
    isMovableExternally = true
    closeOnResignKey = false // Keep open when focus is lost
    hidesOnDeactivate = false
    allowsToolTipsWhenApplicationIsInactive = true
    contentMinSize = NSSize(width: Self.minimumWidth, height: QueueFlow.headerHeight)
  }

  // Positioned as if it were at its full height, so there is room to grow.
  func open(at popupPosition: PopupPosition) {
    open(height: Defaults[.queueWindowSize].height, at: popupPosition, makeKey: false)
    updateMaximumHeight()
    fit(height: contentFlow.windowHeight, animated: false)
  }

  private var contentFlow: QueueFlow {
    QueueFlow(QueueClipboard.shared.arrangement, width: frame.width, maximumHeight: model.maximumHeight)
  }

  private func updateMaximumHeight() {
    let available = screen.map { frame.maxY - $0.visibleFrame.minY } ?? .infinity
    let height = max(Self.minimumHeight, min(Defaults[.queueWindowSize].height, available))
    if model.maximumHeight != height {
      model.maximumHeight = height
    }
  }

  // NSWindow's own frame animation snaps back when the content changes while it runs, which
  // happens whenever the pointer sweeps across the header. This one just heads for the new height.
  private func fit(height: CGFloat, animated: Bool) {
    guard isPresented, !inLiveResize, abs(height - (resize?.end ?? frame.height)) > 0.5 else {
      return
    }

    stopResizing()
    guard animated, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
      setHeight(height)
      return
    }
    let link = displayLink(target: self, selector: #selector(continueResizing))
    resize = Resize(start: frame.height, end: height, startTime: CACurrentMediaTime(), link: link)
    link.add(to: .main, forMode: .common)
  }

  @objc private func continueResizing(_ link: CADisplayLink) {
    guard let resize else {
      return
    }
    let progress = min(1, (CACurrentMediaTime() - resize.startTime) / QueueMotion.duration)
    setHeight(resize.start + (resize.end - resize.start) * QueueMotion.curve.value(at: progress))
    if progress == 1 {
      stopResizing()
    }
  }

  private func stopResizing() {
    resize?.link.invalidate()
    resize = nil
  }

  private func setHeight(_ height: CGFloat) {
    isSettingHeight = true
    setFrame(NSRect(x: frame.minX, y: frame.maxY - height, width: frame.width, height: height), display: true)
    isSettingHeight = false
  }

  override func close() {
    stopResizing()
    super.close()
  }

  // MARK: - Resizing by hand

  // Not inferred as @objc here, because the superclass adopts the delegate protocol without it.
  @objc func windowWillStartLiveResize(_ notification: Notification) {
    stopResizing()
    heightBeforeLiveResize = frame.height
  }

  // Dragging sets how tall the window may get. There is nothing to show beyond the content.
  override func windowWillResize(_ sender: NSWindow, to frameSize: NSSize) -> NSSize {
    guard inLiveResize else {
      return frameSize
    }
    requestedHeight = frameSize.height
    let arrangement = QueueClipboard.shared.arrangement
    let natural = QueueFlow(arrangement, width: frameSize.width, maximumHeight: .infinity).naturalHeight
    let size = NSSize(
      width: max(frameSize.width, Self.minimumWidth),
      height: max(min(frameSize.height, natural), min(Self.minimumHeight, natural))
    )
    return super.windowWillResize(sender, to: size)
  }

  override func saveWindowFrame(frame: NSRect) {
    var saved = Defaults[.queueWindowSize]
    saved.width = max(frame.width, Self.minimumWidth)
    // Making a short window wider says nothing about its height.
    if let requestedHeight, let heightBeforeLiveResize, abs(requestedHeight - heightBeforeLiveResize) > 1 {
      saved.height = max(requestedHeight, Self.minimumHeight)
    }
    Defaults[.queueWindowSize] = saved
    saveWindowPosition()
    updateMaximumHeight()
  }

  override func windowDidEndLiveResize(_ notification: Notification) {
    super.windowDidEndLiveResize(notification)
    heightBeforeLiveResize = nil
    requestedHeight = nil
    fit(height: contentFlow.windowHeight, animated: true)
  }

  override func windowDidMove(_ notification: Notification) {
    guard !isSettingHeight else {
      return
    }
    super.windowDidMove(notification)
    updateMaximumHeight()
  }
}

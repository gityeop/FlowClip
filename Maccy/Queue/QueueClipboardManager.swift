import AppKit
import Defaults
import KeyboardShortcuts
import Sauce

class QueueClipboardManager {
  static let shared = QueueClipboardManager()

  private enum Step {
    case item(HistoryItem)
    case text(String)
  }

  // Gives the target app time to read one paste before the pasteboard changes again.
  private static let stepInterval: TimeInterval = 0.1
  // Gives the target app time to take the keyboard back from the queue window.
  private static let focusInterval: TimeInterval = 0.2
  // How close a click and an app switch are when the click caused the switch.
  private static let activationInterval: TimeInterval = 0.3

  // The event tap sees these before they act, and they leave the insertion point where it is.
  private static let ownShortcuts: [KeyboardShortcuts.Name] = [
    .popup, .queue, .queueClear, .queuePasteAll, .queueToggleSplit, .queueTogglePasteOrder, .queueCycleSeparatorPreset
  ]
  // Most ⌘ shortcuts, like copying or switching apps, don't touch the text. These do.
  private static let editingKeys: [Key] = [
    .z, .x, .a, .return, .keypadEnter, .delete, .forwardDelete, .home, .end,
    .leftArrow, .rightArrow, .upArrow, .downArrow
  ]

  private var eventTap: CFMachPort?
  private var runLoopSource: CFRunLoopSource?
  private var clickMonitor: Any?
  private var activationObservers: [(NotificationCenter, NSObjectProtocol)] = []
  private var lastActivation = Date.distantPast
  private var isInternalPaste = false
  private var steps: [Step] = []
  private var isPasting = false

  // The queue window and its panel never own the menu bar, so this is the app being pasted into
  // even while the window has the keyboard.
  private var targetApp: pid_t? { NSWorkspace.shared.menuBarOwningApplication?.processIdentifier }

  func startMonitoring() {
    stopMonitoring()
    let eventMask = (1 << CGEventType.keyDown.rawValue)
    eventTap = CGEvent.tapCreate(
      tap: .cgSessionEventTap,
      place: .headInsertEventTap,
      options: .defaultTap,
      eventsOfInterest: CGEventMask(eventMask),
      callback: { (_, type, event, _) -> Unmanaged<CGEvent>? in
        guard type == .keyDown else {
          return Unmanaged.passUnretained(event)
        }
        return QueueClipboardManager.shared.handleKeyDown(event)
      },
      userInfo: nil
    )
    if let eventTap = eventTap {
      runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, eventTap, 0)
      CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
      CGEvent.tapEnable(tap: eventTap, enable: true)
    }

    // Clicking the queue window gives it the keyboard without activating FlowClip, so leaving it
    // isn't an app switch.
    activationObservers = [
      (NSWorkspace.shared.notificationCenter, NSWorkspace.didActivateApplicationNotification),
      (NotificationCenter.default, NSWindow.didResignKeyNotification)
    ].map { center, name in
      (center, center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
        self?.lastActivation = .now
      })
    }
    clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseDown) { [weak self] _ in
      self?.handleClick()
    }
  }

  func stopMonitoring() {
    isInternalPaste = false
    if let eventTap = eventTap { CGEvent.tapEnable(tap: eventTap, enable: false) }
    if let runLoopSource = runLoopSource { CFRunLoopRemoveSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes) }
    eventTap = nil
    runLoopSource = nil
    if let clickMonitor { NSEvent.removeMonitor(clickMonitor) }
    activationObservers.forEach { center, observer in center.removeObserver(observer) }
    clickMonitor = nil
    activationObservers = []
  }

  @MainActor
  func pasteAll() {
    guard let text = QueueClipboard.shared.takeAll(for: targetApp) else {
      NSSound.beep()
      return
    }
    paste([.text(text)])
  }

  // A click inside the app being pasted into puts the insertion point somewhere else. A click that
  // only brings the app back, after copying something in another one, doesn't count.
  private func handleClick() {
    guard QueueClipboard.shared.isSeparatorOwed else {
      return
    }
    let click = Date.now
    DispatchQueue.main.asyncAfter(deadline: .now() + Self.activationInterval) {
      if abs(self.lastActivation.timeIntervalSince(click)) > Self.activationInterval {
        QueueClipboard.shared.insertionPointMoved(in: self.targetApp)
      }
    }
  }

  static func movesInsertionPoint(_ event: CGEvent) -> Bool {
    if let shortcut = NSEvent(cgEvent: event).flatMap(KeyboardShortcuts.Shortcut.init(event:)),
       ownShortcuts.contains(where: { $0.shortcut == shortcut }) {
      return false
    }
    guard event.flags.contains(.maskCommand) else {
      return !event.flags.contains(.maskControl)
    }
    let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
    return editingKeys.contains { keyCode == Sauce.shared.keyCode(for: $0) }
  }

  private func handleKeyDown(_ event: CGEvent) -> Unmanaged<CGEvent>? {
    let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
    let isV = keyCode == Sauce.shared.keyCode(for: .v)
    let isC = keyCode == Sauce.shared.keyCode(for: .c)

    // While the queue window has the keyboard, keys don't reach the app being pasted into.
    if QueueClipboard.shared.isSeparatorOwed,
       AppState.shared.appDelegate?.queuePanel.isKeyWindow != true,
       Self.movesInsertionPoint(event) {
      QueueClipboard.shared.insertionPointMoved(in: targetApp)
    }

    guard event.flags.contains(.maskCommand) else {
      return Unmanaged.passUnretained(event)
    }

    if isC, NSApp.isActive {
      // If FlowClip is active, pass focus to the background app and re-trigger copy
      NSApp.deactivate()
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
        let source = CGEventSource(stateID: .hidSystemState)
        let keyDown = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(keyCode), keyDown: true)
        keyDown?.flags = .maskCommand
        let keyUp = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(keyCode), keyDown: false)
        keyUp?.flags = .maskCommand
        keyDown?.post(tap: .cghidEventTap)
        keyUp?.post(tap: .cghidEventTap)
      }
      return nil
    }

    guard isV else {
      return Unmanaged.passUnretained(event)
    }

    if isInternalPaste {
      isInternalPaste = false
      return Unmanaged.passUnretained(event)
    }

    MainActor.assumeIsolated {
      pasteNext()
    }
    return nil
  }

  @MainActor
  private func pasteNext() {
    guard let paste = QueueClipboard.shared.takeNext(for: targetApp) else {
      // The queue is exhausted: swallow the original ⌘V and beep.
      NSSound.beep()
      return
    }

    var steps: [Step] = [.item(paste.item)]
    if let separator = paste.leadingSeparator {
      steps.insert(.text(separator), at: 0)
    }
    if let separator = paste.trailingSeparator {
      steps.append(.text(separator))
    }
    self.paste(steps)
  }

  // Pastes run one after another, so pressing ⌘V quickly can't put an item before the
  // separator of the previous one.
  @MainActor
  private func paste(_ newSteps: [Step]) {
    steps += newSteps
    guard !isPasting else {
      return
    }

    isPasting = true
    let needsFocus = NSApp.isActive || AppState.shared.appDelegate?.queuePanel.isKeyWindow == true
    if needsFocus {
      NSApp.deactivate()
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + (needsFocus ? Self.focusInterval : 0)) {
      self.runNextStep()
    }
  }

  @MainActor
  private func runNextStep() {
    guard !steps.isEmpty else {
      isPasting = false
      return
    }

    isInternalPaste = eventTap != nil
    switch steps.removeFirst() {
    case .item(let item):
      Clipboard.shared.copy(item, removeFormatting: Defaults[.removeFormattingByDefault])
    case .text(let text):
      Clipboard.shared.copy(text, fromMaccy: true)
    }
    Clipboard.shared.paste()

    DispatchQueue.main.asyncAfter(deadline: .now() + Self.stepInterval) {
      self.runNextStep()
    }
  }
}

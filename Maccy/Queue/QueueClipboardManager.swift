import AppKit
import Defaults
import Sauce

class QueueClipboardManager {
  static let shared = QueueClipboardManager()
  private var eventTap: CFMachPort?
  private var runLoopSource: CFRunLoopSource?
  var isInternalPaste = false

  func startMonitoring() {
    stopMonitoring()
    let eventMask = (1 << CGEventType.keyDown.rawValue)
    eventTap = CGEvent.tapCreate(
      tap: .cgSessionEventTap,
      place: .headInsertEventTap,
      options: .defaultTap,
      eventsOfInterest: CGEventMask(eventMask),
      callback: { (proxy, type, event, refcon) -> Unmanaged<CGEvent>? in
        if type == .keyDown {
          let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
          let flags = event.flags
          let isV = keyCode == Sauce.shared.keyCode(for: .v)
          let isC = keyCode == Sauce.shared.keyCode(for: .c)
          let isCommand = flags.contains(.maskCommand)

          if isC && isCommand {
            // If Maccy is active, pass focus to the background app and re-trigger copy
            if NSApp.isActive {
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
          }

          if isV && isCommand {
            if QueueClipboardManager.shared.isInternalPaste {
              QueueClipboardManager.shared.isInternalPaste = false
              return Unmanaged.passRetained(event)
            }
            
            // If Maccy is active, deactivate first so we paste into the target app
            if NSApp.isActive {
               NSApp.deactivate()
            }

            if let item = QueueClipboard.shared.nextToPaste() {
              QueueClipboardManager.shared.isInternalPaste = true
              DispatchQueue.main.asyncAfter(deadline: .now() + (NSApp.isActive ? 0.2 : 0.0)) { 
                // Add extra delay if we just deactivated
                Clipboard.shared.copy(item, removeFormatting: Defaults[.removeFormattingByDefault])
                Clipboard.shared.paste()

                // Paste separator if configured
                let separator = Defaults[.queueSeparator]
                if let separatorValue = separator.value {
                  // Small delay to ensure the main item is pasted first
                  DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    QueueClipboardManager.shared.isInternalPaste = true
                    Clipboard.shared.copy(separatorValue, fromMaccy: true)
                    Clipboard.shared.paste()
                  }
                }
              }
              return nil
            } else {
              // Queue is active but exhausted (and cycle is off)
              // Block the original Command + V and beep
              NSSound.beep()
              return nil
            }
          }
        }
        return Unmanaged.passRetained(event)
      },
      userInfo: nil
    )
    if let eventTap = eventTap {
      runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, eventTap, 0)
      CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
      CGEvent.tapEnable(tap: eventTap, enable: true)
    }
  }

  func stopMonitoring() {
    isInternalPaste = false
    if let eventTap = eventTap { CGEvent.tapEnable(tap: eventTap, enable: false) }
    if let runLoopSource = runLoopSource { CFRunLoopRemoveSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes) }
    eventTap = nil
    runLoopSource = nil
  }
}

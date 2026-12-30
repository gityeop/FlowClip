import Defaults
import KeyboardShortcuts
import Sparkle
import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate {
  var panel: FloatingPanel<ContentView>!
  var queuePanel: QueuePanel!
  private var historyCleanup: Task<Void, Never>?

  private func historyDidClose() {
    AppState.shared.popup.reset()
    historyCleanup?.cancel()
    // Keep the list warm across quick consecutive pastes.
    historyCleanup = Task { @MainActor [weak self] in
      try? await Task.sleep(for: .seconds(5))
      guard !Task.isCancelled, let panel = self?.panel, !panel.isPresented else { return }
      panel.contentView = nil
      for item in AppState.shared.history.all {
        item.cleanupImages()
      }
    }
  }

  @objc
  private lazy var statusItem: NSStatusItem = {
    let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    statusItem.behavior = .removalAllowed
    statusItem.button?.action = #selector(performStatusItemClick)
    statusItem.button?.image = Defaults[.menuIcon].image
    statusItem.button?.imagePosition = .imageLeft
    statusItem.button?.target = self
    return statusItem
  }()

  private var isStatusItemDisabled: Bool {
    Defaults[.ignoreEvents] || Defaults[.enabledPasteboardTypes].isEmpty
  }

  private var statusItemVisibilityObserver: NSKeyValueObservation?

  func applicationWillFinishLaunching(_ notification: Notification) { // swiftlint:disable:this function_body_length
    #if DEBUG
    if CommandLine.arguments.contains("enable-testing") {
      SPUUpdater(hostBundle: Bundle.main,
                 applicationBundle: Bundle.main,
                 userDriver: SPUStandardUserDriver(hostBundle: Bundle.main, delegate: nil),
                 delegate: nil)
      .automaticallyChecksForUpdates = false
    }
    #endif

    // Bridge FloatingPanel via AppDelegate.
    AppState.shared.appDelegate = self

    Clipboard.shared.onNewCopy { item in
      if QueueClipboard.shared.isModeActive {
        // Ignore items already in Maccy or those we just put for pasting
        if !item.fromMaccy {
          QueueClipboard.shared.addFromClipboard(item)
        }
      } else {
        History.shared.add(item)
      }
    }
    Clipboard.shared.start()

    Task {
      for await _ in Defaults.updates(.clipboardCheckInterval, initial: false) {
        Clipboard.shared.restart()
      }
    }

    statusItemVisibilityObserver = observe(\.statusItem.isVisible, options: .new) { _, change in
      if let newValue = change.newValue, Defaults[.showInStatusBar] != newValue {
        Defaults[.showInStatusBar] = newValue
      }
    }

    Task {
      for await value in Defaults.updates(.showInStatusBar) {
        statusItem.isVisible = value
      }
    }

    Task {
      for await value in Defaults.updates(.menuIcon, initial: false) {
        statusItem.button?.image = value.image
      }
    }

    synchronizeMenuIconText()
    Task {
      for await value in Defaults.updates(.showRecentCopyInMenuBar) {
        if value {
          statusItem.button?.title = AppState.shared.menuIconText
        } else {
          statusItem.button?.title = ""
        }
      }
    }

    Task {
      for await _ in Defaults.updates(.ignoreEvents) {
        statusItem.button?.appearsDisabled = isStatusItemDisabled
      }
    }

    Task {
      for await _ in Defaults.updates(.enabledPasteboardTypes) {
        statusItem.button?.appearsDisabled = isStatusItemDisabled
      }
    }
  }

  func applicationDidFinishLaunching(_ aNotification: Notification) {
    migrateUserDefaults()
    disableUnusedGlobalHotkeys()

    panel = FloatingPanel(
      contentRect: NSRect(origin: .zero, size: Defaults[.windowSize]),
      identifier: Bundle.main.bundleIdentifier ?? "org.p0deje.Maccy",
      statusBarButton: statusItem.button,
      onClose: { [weak self] in self?.historyDidClose() },
      onEndLiveResize: {
        if AppState.shared.popup.needsResize {
          AppState.shared.popup.resize(height: AppState.shared.popup.contentHeight)
        }
      }
    ) {
      ContentView()
    }
    // Rebuilding the presentation must not fetch and redecorate the history.
    Task { @MainActor in
      try? await AppState.shared.history.load()
    }
    panel.isMovableByWindowBackground = false
    panel.extraWidthProvider = { Defaults[.showPreviewPanel] ? Popup.previewColumnWidth : 0 }

    queuePanel = QueuePanel(statusBarButton: statusItem.button) {
      QueueClipboard.shared.isModeActive = false
      QueueClipboardManager.shared.stopMonitoring()
    }

    KeyboardShortcuts.onKeyDown(for: .queue) { [weak self] in
      self?.toggleQueue()
    }
    
    KeyboardShortcuts.onKeyDown(for: .queueClear) {
      QueueClipboard.shared.clearWithUndo()
      NSSound.playMorseFeedback()
    }

    KeyboardShortcuts.onKeyDown(for: .queuePasteAll) {
      QueueClipboardManager.shared.pasteAll()
    }

    KeyboardShortcuts.onKeyDown(for: .queueToggleSplit) {
      Defaults[.queueAutoSplitText].toggle()
      NSSound.playMorseFeedback()
    }

    KeyboardShortcuts.onKeyDown(for: .queueTogglePasteOrder) {
      QueueClipboard.shared.reverseOrder()
      NSSound.playMorseFeedback()
    }

    KeyboardShortcuts.onKeyDown(for: .queueCycleSeparatorPreset) {
      _ = QueueSeparator.cycleCurrentPreset()
      NSSound.playMorseFeedback()
    }

    #if DEBUG
    guard !CommandLine.arguments.contains("enable-testing") else {
      return
    }
    #endif

    DispatchQueue.main.async {
      Accessibility.shared.checkAndPresentIfNeeded()
    }
  }

  @MainActor
  func toggleQueuePanel() {
    toggleQueue()
  }

  @MainActor
  func openQueuePanelIfNeeded() {
    guard !queuePanel.isPresented else { return }
    toggleQueue()
  }

  @MainActor
  private func toggleQueue() {
    guard Accessibility.shared.checkAndPresentIfNeeded() else {
      return
    }

    if queuePanel.isPresented {
      queuePanel.close()
    } else {
      QueueClipboard.shared.isModeActive = true
      QueueClipboardManager.shared.startMonitoring()
      queuePanel.open(at: Defaults[.queuePopupPosition])
    }
  }

  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
    panel.toggle(height: AppState.shared.popup.height)
    return true
  }

  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return false
  }

  func applicationWillTerminate(_ notification: Notification) {
    QueueClipboard.shared.discardRemovals()
    if Defaults[.clearOnQuit] {
      AppState.shared.history.clear()
    }
  }

  private func migrateUserDefaults() {
    let isExistingInstall = Defaults[.migrations]["2024-07-01-version-2"] == true

    if Defaults[.migrations]["2024-07-01-version-2"] != true {
      // Start 2.x from scratch.
      Defaults.reset(.migrations)

      // Inverse hide* configuration keys.
      Defaults[.showFooter] = !UserDefaults.standard.bool(forKey: "hideFooter")
      Defaults[.showSearch] = !UserDefaults.standard.bool(forKey: "hideSearch")
      Defaults[.showTitle] = !UserDefaults.standard.bool(forKey: "hideTitle")
      UserDefaults.standard.removeObject(forKey: "hideFooter")
      UserDefaults.standard.removeObject(forKey: "hideSearch")
      UserDefaults.standard.removeObject(forKey: "hideTitle")

      Defaults[.migrations]["2024-07-01-version-2"] = true
    }

    QueueDefaultsMigration.run(isExistingInstall: isExistingInstall)

    if Defaults[.migrations]["2026-02-23-queue-separator-presets"] != true {
      var presets = QueueSeparator.normalizedPresetSlots(Defaults[.queueSeparatorPresets])
      let legacyCustomSeparator = Defaults[.customQueueSeparator]
      if !legacyCustomSeparator.isEmpty {
        presets[0] = legacyCustomSeparator
      }

      Defaults[.queueSeparatorPresets] = presets
      Defaults[.queueActiveSeparatorPresetIndex] = QueueSeparator.normalizedPresetIndex(
        Defaults[.queueActiveSeparatorPresetIndex],
        presets: presets
      )
      Defaults[.migrations]["2026-02-23-queue-separator-presets"] = true
    }

    if Defaults[.migrations]["2026-04-17-queue-separator-preset-modes"] != true {
      let presets = QueueSeparator.normalizedPresetSlots(Defaults[.queueSeparatorPresets])
      Defaults[.queueSeparatorPresets] = presets
      Defaults[.queueSeparatorPresetModes] = QueueSeparator.migrateLegacyPresetModes(
        Defaults[.queueSeparatorPresetModes],
        presetValues: presets,
        activePresetIndex: Defaults[.queueActiveSeparatorPresetIndex],
        currentSeparator: Defaults[.queueSeparator]
      )
      _ = QueueSeparator.selectPreset(Defaults[.queueActiveSeparatorPresetIndex])
      Defaults[.migrations]["2026-04-17-queue-separator-preset-modes"] = true
    }

    // The following defaults are not used in Maccy 2.x
    // and should be removed in 3.x.
    // - LaunchAtLogin__hasMigrated
    // - avoidTakingFocus
    // - saratovSeparator
    // - maxMenuItemLength
    // - maxMenuItems
  }

  @objc
  private func performStatusItemClick() {
    if let event = NSApp.currentEvent {
      let modifierFlags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)

      if modifierFlags.contains(.option) {
        Defaults[.ignoreEvents].toggle()

        if modifierFlags.contains(.shift) {
          Defaults[.ignoreOnlyNextEvent] = Defaults[.ignoreEvents]
        }

        return
      }
    }

    panel.toggle(height: AppState.shared.popup.height, at: .statusItem)
  }

  private func synchronizeMenuIconText() {
    _ = withObservationTracking {
      AppState.shared.menuIconText
    } onChange: {
      DispatchQueue.main.async {
        if Defaults[.showRecentCopyInMenuBar] {
          self.statusItem.button?.title = AppState.shared.menuIconText
        }
        self.synchronizeMenuIconText()
      }
    }
  }

  private func disableUnusedGlobalHotkeys() {
    let names: [KeyboardShortcuts.Name] = [.delete, .pin]
    KeyboardShortcuts.disable(names)

    NotificationCenter.default.addObserver(
      forName: Notification.Name("KeyboardShortcuts_shortcutByNameDidChange"),
      object: nil,
      queue: nil
    ) { notification in
      if let name = notification.userInfo?["name"] as? KeyboardShortcuts.Name, names.contains(name) {
        KeyboardShortcuts.disable(name)
      }
    }
  }
}

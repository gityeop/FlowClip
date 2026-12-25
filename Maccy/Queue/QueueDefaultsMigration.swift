import AppKit
import Defaults

// New installs start with no separator and paste in the order things were copied. Installs from
// before that change keep the behaviour they had, even if they never touched a queue setting.
enum QueueDefaultsMigration {
  static let name = "2026-12-24-queue-pieces"

  private static let presetMigrations = [
    "2026-02-23-queue-separator-presets", "2026-04-17-queue-separator-preset-modes"
  ]
  private static let previousWindowSize = NSSize(width: 260, height: 360)

  // Has to run before the other queue migrations, because they read these defaults.
  static func run(
    isExistingInstall: Bool,
    storedKeys: Set<String> = storedKeysOfThisApp
  ) {
    guard Defaults[.migrations][name] != true else {
      return
    }

    if isExistingInstall {
      keepPreviousDefaults(storedKeys: storedKeys)
      keepBareComma()
      growWindow()
    } else {
      // There are no presets to convert. Left to run, these would save "no separator" as the first
      // one, and the preset shortcut would switch away from the separator chosen in the window.
      presetMigrations.forEach { Defaults[.migrations][$0] = true }
    }
    Defaults[.migrations][name] = true
  }

  // UserDefaults also answers with registered defaults, so ask for what is really on disk.
  static var storedKeysOfThisApp: Set<String> {
    guard let bundleIdentifier = Bundle.main.bundleIdentifier,
          let domain = UserDefaults.standard.persistentDomain(forName: bundleIdentifier) else {
      return []
    }
    return Set(domain.keys)
  }

  private static func keepPreviousDefaults(storedKeys: Set<String>) {
    if !storedKeys.contains(Defaults.Keys.queuePasteLifo.name) {
      Defaults[.queuePasteLifo] = true
    }
    if !storedKeys.contains(Defaults.Keys.queueSeparator.name) {
      Defaults[.queueSeparator] = .custom
    }
    if !storedKeys.contains(Defaults.Keys.customQueueSeparator.name) {
      Defaults[.customQueueSeparator] = ", "
    }
    if !storedKeys.contains(Defaults.Keys.queueSeparatorPresets.name) {
      Defaults[.queueSeparatorPresets] = QueueSeparator.normalizedPresetSlots([", "])
    }
  }

  // "Comma" used to paste "," without a space.
  private static func keepBareComma() {
    let comma = QueueSeparator.comma
    if Defaults[.queueSeparator] == comma || Defaults[.queueSeparatorPresetModes].contains(comma.rawValue) {
      Defaults[.queueCommaHasSpace] = false
    }
  }

  private static func growWindow() {
    let saved = Defaults[.queueWindowSize]
    let minimum = Defaults.Keys.queueWindowSize.defaultValue
    Defaults[.queueWindowSize] = saved == previousWindowSize
      ? minimum
      : NSSize(width: max(saved.width, minimum.width), height: max(saved.height, minimum.height))
  }
}

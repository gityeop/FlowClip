import Defaults
import XCTest
@testable import FlowClip

final class QueueDefaultsMigrationTests: QueueTestCase {
  override func setUp() {
    super.setUp()
    Defaults[.migrations][QueueDefaultsMigration.name] = nil
    Defaults.reset(
      .queuePasteLifo, .queueSeparator, .customQueueSeparator, .queueSeparatorPresets,
      .queueSeparatorPresetModes, .queueActiveSeparatorPresetIndex, .queueCommaHasSpace, .queueWindowSize
    )
  }

  func testNewInstallPastesInCopyOrderWithoutSeparator() {
    QueueDefaultsMigration.run(isExistingInstall: false, storedKeys: [])

    XCTAssertFalse(Defaults[.queuePasteLifo])
    XCTAssertEqual(QueueSeparator.currentValue, "")
    XCTAssertNil(QueueSeparatorChoice.customValue)
    XCTAssertEqual(Defaults[.queueWindowSize], NSSize(width: 344, height: 310))
  }

  func testNewInstallHasNoPresetToCycleTo() {
    QueueDefaultsMigration.run(isExistingInstall: false, storedKeys: [])
    XCTAssertEqual(Defaults[.migrations]["2026-02-23-queue-separator-presets"], true)
    XCTAssertEqual(Defaults[.migrations]["2026-04-17-queue-separator-preset-modes"], true)

    QueueSeparatorChoice.space.select()
    QueueSeparator.cycleCurrentPreset()

    XCTAssertEqual(QueueSeparator.currentValue, " ")
  }

  func testExistingInstallThatNeverChangedAnythingKeepsItsBehaviour() {
    Defaults[.queueWindowSize] = NSSize(width: 260, height: 360)

    QueueDefaultsMigration.run(isExistingInstall: true, storedKeys: [])

    XCTAssertTrue(Defaults[.queuePasteLifo])
    XCTAssertEqual(QueueSeparator.currentValue, ", ")
    XCTAssertEqual(Defaults[.queueSeparatorPresets].first, ", ")
    XCTAssertEqual(Defaults[.queueWindowSize], NSSize(width: 344, height: 310))
  }

  func testExistingInstallKeepsStoredChoices() {
    Defaults[.queuePasteLifo] = false
    Defaults[.queueSeparator] = .none
    Defaults[.customQueueSeparator] = " / "
    Defaults[.queueSeparatorPresets] = ["", " / "]
    Defaults[.queueWindowSize] = NSSize(width: 420, height: 500)

    QueueDefaultsMigration.run(
      isExistingInstall: true,
      storedKeys: ["queuePasteLifo", "queueSeparator", "customQueueSeparator", "queueSeparatorPresets", "queueWindowSize"]
    )

    XCTAssertFalse(Defaults[.queuePasteLifo])
    XCTAssertEqual(QueueSeparator.currentValue, "")
    XCTAssertEqual(QueueSeparatorChoice.customValue, " / ")
    XCTAssertEqual(Defaults[.queueSeparatorPresets], ["", " / "])
    XCTAssertEqual(Defaults[.queueWindowSize], NSSize(width: 420, height: 500))
  }

  func testExistingCommaStaysWithoutSpace() {
    Defaults[.queueSeparator] = .comma

    QueueDefaultsMigration.run(isExistingInstall: true, storedKeys: ["queueSeparator"])

    XCTAssertEqual(QueueSeparator.currentValue, ",")
  }

  func testRunsOnce() {
    QueueDefaultsMigration.run(isExistingInstall: true, storedKeys: [])
    Defaults[.queuePasteLifo] = false

    QueueDefaultsMigration.run(isExistingInstall: true, storedKeys: [])

    XCTAssertFalse(Defaults[.queuePasteLifo])
  }

  func testStoredKeysIgnoreRegisteredDefaults() {
    UserDefaults.standard.removeObject(forKey: "queuePasteLifo")
    XCTAssertNotNil(UserDefaults.standard.object(forKey: "queuePasteLifo"))
    XCTAssertFalse(QueueDefaultsMigration.storedKeysOfThisApp.contains("queuePasteLifo"))

    Defaults[.queuePasteLifo] = false
    XCTAssertTrue(QueueDefaultsMigration.storedKeysOfThisApp.contains("queuePasteLifo"))
  }
}

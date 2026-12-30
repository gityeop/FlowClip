import AppKit
import Defaults
import KeyboardShortcuts
import Sauce
import XCTest
@testable import FlowClip

class QueueTestCase: XCTestCase {
  private let saved: [() -> Void] = {
    func keep<Value>(_ key: Defaults.Key<Value>) -> () -> Void {
      let value = Defaults[key]
      return { Defaults[key] = value }
    }
    return [
      keep(.queueAutoSplitText), keep(.queuePasteLifo), keep(.queueCyclePaste), keep(.queueSeparator), keep(.customQueueSeparator),
      keep(.queueCommaHasSpace), keep(.queueSeparatorPresets), keep(.queueSeparatorPresetModes),
      keep(.queueActiveSeparatorPresetIndex), keep(.queueWindowSize), keep(.migrations)
    ]
  }()

  let queue = QueueClipboard()
  let app: pid_t = 100

  override func setUp() {
    super.setUp()
    Defaults[.queueAutoSplitText] = false
    Defaults[.queuePasteLifo] = false
    Defaults[.queueCyclePaste] = false
    Defaults[.queueCommaHasSpace] = true
    use(", ")
  }

  override func tearDown() {
    queue.clear()
    saved.forEach { $0() }
    super.tearDown()
  }

  func use(_ separator: String) {
    Defaults[.queueSeparator] = .custom
    Defaults[.customQueueSeparator] = separator
  }

  func text(_ value: String) -> HistoryItem {
    HistoryItem(contents: [
      HistoryItemContent(type: NSPasteboard.PasteboardType.string.rawValue, value: Data(value.utf8))
    ])
  }

  func image(bytes: Int = 8) -> HistoryItem {
    HistoryItem(contents: [
      HistoryItemContent(type: NSPasteboard.PasteboardType.tiff.rawValue, value: Data(repeating: 1, count: bytes))
    ])
  }

  func add(_ values: String...) {
    values.forEach { queue.add(text($0)) }
  }

  func id(_ value: String) -> UUID {
    queue.items.first { $0.content.text == value }!.id
  }

  var order: [String] { queue.items.map { $0.content.kind == .image ? "image" : $0.content.text } }
  var waiting: [String] { queue.items.filter { !$0.isPasted }.map(\.content.text) }

  // Presses ⌘V and returns everything that lands in the document.
  @discardableResult
  func paste(in app: pid_t? = nil) -> String? {
    queue.takeNext(for: app ?? self.app).map { paste in
      (paste.leadingSeparator ?? "") + (paste.item.text ?? "") + (paste.trailingSeparator ?? "")
    }
  }
}

final class QueueTests: QueueTestCase {
  // MARK: - Order

  func testAutoSplitRestoresExistingAndIncomingCopies() {
    let first = text("  one\r\n\r\n two  ")
    queue.addFromClipboard(first)
    Defaults[.queueAutoSplitText] = true
    XCTAssertEqual(order, ["one", "two"])
    queue.addFromClipboard(text("three\nfour"))
    XCTAssertEqual(order, ["one", "two", "three", "four"])
    Defaults[.queueAutoSplitText] = false
    XCTAssertEqual(queue.items.compactMap { $0.item.text }, ["  one\r\n\r\n two  ", "three\nfour"])
    XCTAssertTrue(queue.items.first?.item === first)
    Defaults[.queueAutoSplitText] = true
    XCTAssertEqual(queue.takeAll(for: app), "one, two, three, four")
  }

  func testSplitKeepsHistoryItemsTogetherAndRespectsOrder() {
    Defaults[.queuePasteLifo] = true
    let history = text("a\nb")
    queue.toggle(history)
    Defaults[.queueAutoSplitText] = true
    queue.addFromClipboard(text("c\nd"))
    XCTAssertEqual(order, ["d", "c", "b", "a"])
    XCTAssertEqual(queue.pendingPosition(of: history), 3)
    queue.toggle(history)
    XCTAssertEqual(order, ["d", "c"])
    Defaults[.queueAutoSplitText] = false
    XCTAssertEqual(order, ["c\nd"])
  }

  func testJoiningDoesNotRepeatPastedOrDeletedLines() {
    Defaults[.queueAutoSplitText] = true
    add("a\nb\nc\nd")
    _ = paste()
    queue.removeWithUndo(id: id("c"))
    Defaults[.queueAutoSplitText] = false
    XCTAssertEqual(waiting, ["b\nd"])
    queue.undoRemoval()
    XCTAssertEqual(waiting, ["b\nc\nd"])
    Defaults[.queueAutoSplitText] = true
    XCTAssertEqual(waiting, ["b", "c", "d"])
  }

  func testSplitRetainsStoredOriginalUntilClear() throws {
    let original = text(String(repeating: "x", count: HistoryItemContent.externalStorageThreshold) + "\nlast")
    let content = try XCTUnwrap(original.contents.first)
    queue.add(original)
    Defaults[.queueAutoSplitText] = true
    XCTAssertEqual(queue.items.count, 2)
    XCTAssertTrue(content.hasStoredValueFile)
    Defaults[.queueAutoSplitText] = false
    XCTAssertTrue(queue.items.first?.item === original)
    XCTAssertTrue(content.hasStoredValueFile)
    queue.clear()
    XCTAssertFalse(content.hasStoredValueFile)
  }

  func testUndoClearUsesCurrentSplitSetting() {
    add("one\ntwo")
    queue.clearWithUndo()
    Defaults[.queueAutoSplitText] = true
    queue.undoRemoval()
    XCTAssertEqual(order, ["one", "two"])
    queue.clearWithUndo()
    Defaults[.queueAutoSplitText] = false
    queue.undoRemoval()
    XCTAssertEqual(order, ["one\ntwo"])
  }

  func testPastesInCopyOrder() {
    add("a", "b", "c")

    XCTAssertEqual([paste(), paste(), paste(), paste()], ["a, ", "b, ", "c", nil])
    XCTAssertEqual(queue.refusals, 1)
  }

  func testNewestFirstPutsNewItemsInFrontOfWaitingOnes() {
    Defaults[.queuePasteLifo] = true
    add("a", "b", "c")
    XCTAssertEqual(order, ["c", "b", "a"])

    paste()
    add("d")

    XCTAssertEqual(order, ["c", "d", "b", "a"])
    XCTAssertEqual(paste(), "d, ")
  }

  func testReverseOrderOnlyTouchesWaitingItems() {
    add("a", "b", "c", "d")
    paste()

    queue.reverseOrder()

    XCTAssertTrue(Defaults[.queuePasteLifo])
    XCTAssertEqual(order, ["a", "d", "c", "b"])
    XCTAssertEqual(paste(), "d, ")
    queue.reverseOrder()
    XCTAssertEqual(order, ["a", "d", "b", "c"])
  }

  func testReversingKeepsManualOrder() {
    add("a", "b", "c")
    queue.move(itemWithID: id("c"), beforeItemWithID: id("a"))
    XCTAssertEqual(order, ["c", "a", "b"])

    queue.reverseOrder()

    XCTAssertEqual(order, ["b", "a", "c"])
  }

  func testMoveStaysAmongWaitingItems() {
    add("a", "b", "c")
    paste()

    queue.move(itemWithID: id("c"), beforeItemWithID: id("a"))
    queue.move(itemWithID: id("a"), beforeItemWithID: id("c"))
    queue.moveToEnd(itemWithID: id("a"))
    XCTAssertEqual(order, ["a", "b", "c"])

    queue.moveToEnd(itemWithID: id("b"))
    XCTAssertEqual(order, ["a", "c", "b"])
  }

  func testStartPastingContinuesFromThatItem() {
    add("a", "b", "c")

    queue.startPasting(from: id("b"))
    XCTAssertEqual(waiting, ["b", "c"])

    queue.startPasting(from: id("a"))
    XCTAssertEqual(waiting, ["a", "b", "c"])
  }

  // MARK: - Separator

  func testNoSeparatorPastesItemsOnly() {
    Defaults[.queueSeparator] = .none
    add("a", "b")

    XCTAssertEqual([paste(), paste()], ["a", "b"])
  }

  func testItemAddedAfterTheLastPasteIsStillSeparated() {
    add("a")
    XCTAssertEqual(paste(), "a")

    add("b", "c")

    XCTAssertEqual([paste(), paste()], [", b, ", "c"])
  }

  func testOwedSeparatorIsDroppedInAnotherApp() {
    add("a")
    paste()
    add("b", "c")

    XCTAssertEqual(paste(in: 200), "b, ")
  }

  func testOwedSeparatorIsDroppedOnceTheInsertionPointMoves() {
    add("a")
    paste()
    queue.insertionPointMoved(in: 200)
    XCTAssertTrue(queue.isSeparatorOwed)

    queue.insertionPointMoved(in: app)
    add("b")

    XCTAssertEqual(paste(), "b")
  }

  func testOwedSeparatorIsDroppedWhenTheQueueIsCleared() {
    add("a")
    paste()
    queue.clearWithUndo()
    add("b")

    XCTAssertEqual(paste(), "b")
  }

  func testOwedSeparatorIsDroppedWhenTheQueueCloses() {
    queue.isModeActive = true
    add("a")
    paste()

    queue.isModeActive = false
    add("b")

    XCTAssertEqual(paste(), "b")
  }

  func testOwedSeparatorFromPastingWithTheWindowClosedIsDroppedOnOpening() {
    add("a")
    XCTAssertEqual(queue.takeAll(for: app), "a")

    queue.isModeActive = true
    add("b")

    XCTAssertEqual(paste(), "b")
  }

  func testKeysThatMoveTheInsertionPoint() throws {
    let saved = KeyboardShortcuts.getShortcut(for: .queuePasteAll)
    defer { KeyboardShortcuts.setShortcut(saved, for: .queuePasteAll) }
    KeyboardShortcuts.setShortcut(.init(.t, modifiers: [.option, .shift]), for: .queuePasteAll)

    let expected: [(Key, CGEventFlags, Bool)] = [
      (.b, [], true), (.leftArrow, [], true), (.t, .maskAlternate, true),
      (.t, [.maskAlternate, .maskShift], false), (.space, .maskControl, false),
      (.z, .maskCommand, true), (.z, [.maskCommand, .maskShift], true), (.leftArrow, .maskCommand, true),
      (.c, .maskCommand, false), (.v, .maskCommand, false), (.tab, .maskCommand, false)
    ]
    for (key, flags, moves) in expected {
      let code = Sauce.shared.keyCode(for: key)
      let event = try XCTUnwrap(CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: true))
      event.flags = flags
      XCTAssertEqual(QueueClipboardManager.movesInsertionPoint(event), moves, "\(key) \(flags)")
    }
  }

  func testChoiceFollowsTheTextThatIsPasted() {
    let expected: [(String, QueueSeparatorChoice)] = [
      (", ", .comma), (",", .comma), (" ", .space), ("\\t", .tab), ("\\n", .newline), ("", .none), (" / ", .custom)
    ]
    for (text, choice) in expected {
      use(text)
      XCTAssertEqual(QueueSeparatorChoice(QueueSeparator.currentValue), choice, text)
      XCTAssertEqual(QueueSeparatorChoice.customValue != nil, choice == .custom, text)
    }
  }

  func testChoosingBuiltInKeepsTheCustomSeparator() {
    use(" / ")

    QueueSeparatorChoice.tab.select()
    XCTAssertEqual(QueueSeparator.currentValue, "\t")
    XCTAssertEqual(QueueSeparatorChoice.customValue, " / ")

    QueueSeparatorChoice.custom.select()
    XCTAssertEqual(QueueSeparator.currentValue, " / ")
  }

  func testCommaTypedWithoutSpaceStaysWithoutSpace() {
    use(",")
    QueueSeparatorChoice.space.select()
    QueueSeparatorChoice.comma.select()
    XCTAssertEqual(QueueSeparator.currentValue, ",")

    use("")
    QueueSeparatorChoice.space.select()
    QueueSeparatorChoice.comma.select()
    XCTAssertEqual(QueueSeparator.currentValue, ", ")
  }

  func testTypingACustomSeparatorLeavesTheChoiceToTheWindow() {
    Defaults[.queueSeparatorPresets] = QueueSeparator.defaultPresetSlots
    Defaults[.queueSeparatorPresetModes] = QueueSeparator.defaultPresetModes
    Defaults[.queueActiveSeparatorPresetIndex] = 0
    Defaults[.queueSeparator] = .space

    QueueSeparator.savePreset(" / ", at: 2)
    XCTAssertEqual(QueueSeparator.currentValue, " ")
    XCTAssertEqual(QueueSeparatorChoice.customValue, " / ")

    QueueSeparator.offerPreset(at: 5)
    XCTAssertEqual(QueueSeparatorChoice.customValue, " / ")

    QueueSeparator.deletePreset(at: 2)
    XCTAssertNil(QueueSeparatorChoice.customValue)
    XCTAssertEqual(QueueSeparator.currentValue, " ")
  }

  func testPresetSavedAsBuiltInShowsItsText() {
    Defaults[.queueSeparatorPresets] = QueueSeparator.defaultPresetSlots
    Defaults[.queueSeparatorPresetModes] = [QueueSeparator.newline.rawValue] + QueueSeparator.defaultPresetModes.dropFirst()

    XCTAssertEqual(QueueSeparator.presetText(at: 0), "\\n")
  }

  // MARK: - Repeat

  func testRepeatStartsOverAndSeparatesEveryItem() {
    Defaults[.queueCyclePaste] = true
    add("a", "b")

    XCTAssertEqual([paste(), paste(), paste()], ["a, ", "b, ", "a, "])
    XCTAssertEqual(waiting, ["b"])
    XCTAssertFalse(queue.isSeparatorOwed)
  }

  func testTurningRepeatOnAfterTheEndStartsOver() {
    add("a", "b")
    paste()
    paste()
    Defaults[.queueCyclePaste] = true

    XCTAssertEqual(paste(), ", a, ")
  }

  func testRepeatWithNothingQueuedIsRefused() {
    Defaults[.queueCyclePaste] = true

    XCTAssertNil(paste())
    XCTAssertNil(queue.takeAll(for: app))
    XCTAssertEqual(queue.refusals, 2)
  }

  // MARK: - Paste all

  func testPasteAllPastesOnlyWhatIsLeft() {
    add("a", "b", "c")
    paste()

    XCTAssertEqual(queue.takeAll(for: app), "b, c")
    XCTAssertEqual(waiting, [])
    XCTAssertNil(queue.takeAll(for: app))
  }

  func testPasteAllLeavesImagesWaiting() {
    add("a")
    queue.add(image())
    add("b")
    XCTAssertEqual(queue.arrangement.bulk.map(\.content.text), ["a", "b"])

    XCTAssertEqual(queue.takeAll(for: app), "a, b")

    XCTAssertEqual(order, ["a", "b", "image"])
    XCTAssertEqual(queue.pendingCount, 1)
    XCTAssertNil(queue.takeAll(for: app))
  }

  func testPasteAllWithRepeatEndsWithSeparatorAndStartsOver() {
    Defaults[.queueCyclePaste] = true
    add("a", "b", "c")
    paste()

    XCTAssertEqual(queue.takeAll(for: app), "b, c, ")
    XCTAssertEqual(waiting, ["a", "b", "c"])
  }

  func testPasteAllOwesASeparatorToo() {
    add("a", "b")
    XCTAssertEqual(queue.takeAll(for: app), "a, b")

    add("c", "d")

    XCTAssertEqual(queue.takeAll(for: app), ", c, d")
  }

  // MARK: - Removing

  func testUndoPutsItemsBackWhereTheyWere() {
    add("a", "b", "c", "d")
    queue.removeWithUndo(id: id("b"))
    queue.removeWithUndo(id: id("c"))
    XCTAssertEqual(order, ["a", "d"])

    queue.undoRemoval()
    XCTAssertEqual(order, ["a", "c", "d"])
    queue.undoRemoval()
    XCTAssertEqual(order, ["a", "b", "c", "d"])
    XCTAssertFalse(queue.canUndoRemoval)
  }

  func testOnlyClearingAVisibleQueueResetsThePieceList() {
    add("a", "b")
    let initial = queue.clearGeneration
    queue.removeWithUndo(id: id("a"))
    XCTAssertEqual(queue.clearGeneration, initial)
    queue.clearWithUndo()
    XCTAssertEqual(queue.clearGeneration, initial + 1)
    queue.clearWithUndo()
    queue.undoRemoval()
    XCTAssertEqual(queue.clearGeneration, initial + 1)
    XCTAssertEqual(order, ["b"])
  }

  func testUndoRestoresTheFirstItemAndAClearedQueue() {
    add("a", "b", "c")
    paste()
    queue.removeWithUndo(id: id("b"))
    queue.undoRemoval()
    XCTAssertEqual(order, ["a", "b", "c"])

    queue.clearWithUndo()
    XCTAssertEqual(order, [])
    queue.undoRemoval()

    XCTAssertEqual(order, ["a", "b", "c"])
    XCTAssertEqual(waiting, ["b", "c"])
  }

  func testUndoAfterReversingFindsTheMirroredPlace() {
    add("a", "b", "c")
    queue.removeWithUndo(id: id("b"))
    queue.reverseOrder()

    queue.undoRemoval()

    XCTAssertEqual(order, ["c", "b", "a"])
  }

  func testUndoClearAfterNewCopiesAndReversal() {
    add("a", "b", "c")
    paste()
    queue.clearWithUndo()
    add("d")
    queue.reverseOrder()
    queue.undoRemoval()
    XCTAssertEqual(order, ["a", "d", "c", "b"])
    XCTAssertEqual(waiting, ["d", "c", "b"])
  }

  func testUndoClearedQueueAfterReversing() {
    add("a", "b", "c")
    queue.clearWithUndo()
    queue.reverseOrder()

    queue.undoRemoval()

    XCTAssertEqual(order, ["c", "b", "a"])
  }

  func testUndoKeepsPastedItemsInFront() {
    add("a", "b", "c")
    queue.removeWithUndo(id: id("a"))
    paste()

    queue.undoRemoval()

    XCTAssertEqual(order, ["b", "a", "c"])
    XCTAssertEqual(waiting, ["a", "c"])
  }

  func testStoredFilesLiveUntilTheRemovalIsFinal() throws {
    queue.add(image(bytes: HistoryItemContent.externalStorageThreshold + 1))
    let item = try XCTUnwrap(queue.items.first)
    let content = try XCTUnwrap(item.item.contents.first)
    XCTAssertNotNil(content.valueFileName)
    XCTAssertNotNil(content.resolvedValue)

    queue.removeWithUndo(id: item.id)
    XCTAssertNotNil(content.resolvedValue)

    queue.undoRemoval()
    XCTAssertNotNil(content.resolvedValue)

    queue.removeWithUndo(id: item.id)
    queue.discardRemovals()
    XCTAssertNil(content.resolvedValue)
    XCTAssertFalse(queue.canUndoRemoval)
  }

  // MARK: - Pointer

  func testRemoveButtonStaysPutForRepeatedRemovals() {
    let model = QueueWindowModel()
    add("wide first item", "b", "c")
    func flow() -> QueueFlow { QueueFlow(queue.arrangement, width: 344, maximumHeight: 310) }

    let first = flow().pieces[0].frame
    let corner = CGPoint(x: first.minX - 4, y: first.minY + QueueFlow.headerHeight)
    model.pointerMoved(to: corner, in: flow())
    XCTAssertEqual(model.hoveredItem, id("wide first item"))
    XCTAssertEqual(model.removeButtonCenter(in: flow()), corner)

    for expected in ["b", "c"] {
      let before = flow()
      let hovered = model.hoveredItem!
      model.removed(hovered, from: before)
      queue.removeWithUndo(id: hovered)
      XCTAssertEqual(model.hoveredItem, id(expected))
      XCTAssertEqual(model.removeButtonCenter(in: flow()), corner)
    }
  }

  func testHoveringAControlShowsItsResultUntilPressed() {
    let model = QueueWindowModel()
    add("a", "b")
    let flow = QueueFlow(queue.arrangement, width: 344, maximumHeight: 310)
    model.controlFrames[.order] = CGRect(x: 270, y: 10, width: 30, height: 28)

    model.pointerMoved(to: CGPoint(x: 280, y: 20), in: flow)
    XCTAssertEqual(model.shown(queue.arrangement).items.map(\.content.text), ["b", "a"])
    XCTAssertEqual(order, ["a", "b"])

    queue.reverseOrder()
    model.pressed(.order)
    XCTAssertEqual(model.shown(queue.arrangement), queue.arrangement)
  }
}

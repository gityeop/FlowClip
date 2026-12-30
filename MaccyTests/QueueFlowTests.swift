import Defaults
import XCTest
@testable import FlowClip

final class QueueFlowTests: QueueTestCase {
  private func flow(maximumHeight: CGFloat = 310, width: CGFloat = 344) -> QueueFlow {
    QueueFlow(queue.arrangement, width: width, maximumHeight: maximumHeight)
  }

  func testLongQueueKeepsScrollExtentAndRendersNearbyRows() {
    use("\n")
    for index in 0..<100 { queue.add(text("Row \(index)")) }
    let layout = flow()
    XCTAssertEqual(layout.pieces.count, 100)
    XCTAssertTrue(layout.hasFooter)
    let start = layout.renderRange(offset: 0)
    let end = layout.renderRange(offset: layout.contentHeight - layout.viewportHeight)
    XCTAssertTrue(start.contains(layout.pieces[0].frame.midY))
    XCTAssertFalse(start.contains(layout.pieces[99].frame.midY))
    XCTAssertFalse(end.contains(layout.pieces[0].frame.midY))
    XCTAssertTrue(end.contains(layout.pieces[99].frame.midY))
    let middle = layout.renderRange(offset: layout.contentHeight / 2)
    XCTAssertTrue(middle.contains(layout.contentHeight / 2 + layout.viewportHeight))
  }

  func testNewlineBreaksTheLine() {
    use(", ")
    add("a", "b", "c")
    XCTAssertEqual(Set(flow().pieces.map(\.frame.midY)).count, 1)
    XCTAssertEqual(flow().marks.map(\.text), [",", ","])

    use("\\n")
    let pieces = flow().pieces
    XCTAssertEqual(Set(pieces.map(\.frame.minX)).count, 1)
    XCTAssertEqual(pieces.map(\.frame.minY), pieces.map(\.frame.minY).sorted())
    XCTAssertEqual(Set(pieces.map(\.frame.minY)).count, 3)
  }

  func testRepeatShowsTheFirstItemAgain() {
    add("a", "b")
    XCTAssertNil(flow().ghost)

    Defaults[.queueCyclePaste] = true

    XCTAssertEqual(queue.arrangement.returning?.content.text, "a")
    XCTAssertNotNil(flow().ghost)
    XCTAssertEqual(flow().marks.count, 2)
  }

  func testNothingIsCutOffForAnyCombination() {
    let long = String(repeating: "아주 긴 한국어 문장입니다 ", count: 12)
    for count in [1, 2, 5, 12, 40] {
      queue.clear()
      for index in 0..<count {
        queue.add(index % 5 == 3 ? image() : text(index % 7 == 1 ? long : index % 4 == 2 ? "줄 1\n줄 2" : "항목 \(index)"))
      }
      for separator in [", ", " ", "\\t", "\\n", "", " / ", "-\\n-"] {
        for repeats in [false, true] {
          use(separator)
          Defaults[.queueCyclePaste] = repeats
          let flow = flow()
          let name = "\(count) \(separator) \(repeats)"
          let button = CGRect(x: 344 - 12 - 32, y: flow.windowHeight - 10 - 32, width: 32, height: 32)

          XCTAssertLessThanOrEqual(flow.windowHeight, 310, name)
          for piece in flow.pieces {
            XCTAssertGreaterThanOrEqual(piece.frame.minX, 16, name)
            XCTAssertLessThanOrEqual(piece.frame.maxX, 344 - 16 + 0.5, name)
            XCTAssertLessThanOrEqual(piece.frame.maxY, flow.contentHeight, name)
          }
          for (piece, next) in zip(flow.pieces, flow.pieces.dropFirst()) {
            XCTAssertFalse(piece.frame.intersects(next.frame), name)
          }

          XCTAssertEqual(flow.ghost != nil, repeats, name)
          if let ghost = flow.ghost {
            // Pinned to the bottom of the window when there is a footer, inside the content otherwise.
            let shown = flow.hasFooter ? ghost : ghost.offsetBy(dx: 0, dy: QueueFlow.headerHeight)
            XCTAssertLessThanOrEqual(shown.maxY, flow.windowHeight, name)
            XCTAssertLessThanOrEqual(shown.maxX, 344 - 16 + 0.5, name)
            XCTAssertFalse(shown.intersects(button), name)
          }
          if !flow.hasFooter {
            for piece in flow.pieces {
              XCTAssertFalse(piece.frame.offsetBy(dx: 0, dy: QueueFlow.headerHeight).intersects(button), name)
            }
          }
        }
      }
    }
  }

  func testWindowGrowsWithContentUpToTheMaximum() {
    let empty = flow().windowHeight
    add("a")
    XCTAssertEqual(flow().windowHeight, empty)

    use("\\n")
    (0..<4).forEach { add("item \($0)") }
    XCTAssertGreaterThan(flow().windowHeight, empty)
    XCTAssertFalse(flow().hasFooter)

    (0..<20).forEach { add("more \($0)") }
    XCTAssertEqual(flow().windowHeight, 310)
    XCTAssertTrue(flow().hasFooter)
    XCTAssertGreaterThan(flow().contentHeight, flow().viewportHeight)
  }

  // Without this the height chosen by dragging is forgotten.
  func testPanelHearsAboutResizing() {
    XCTAssertTrue(QueuePanel.instancesRespond(to: #selector(NSWindowDelegate.windowWillStartLiveResize(_:))))
  }

  func testPointerSearchMatchesNearestFrameOnMixedRows() {
    for index in 0..<30 {
      queue.add(index % 3 == 0 ? text("a\nb\nc") : text("item \(index)"))
    }
    let layout = flow()
    for y in stride(from: 0, through: Int(layout.contentHeight), by: 9) {
      for x in stride(from: 0, through: 344, by: 17) {
        let point = CGPoint(x: x, y: y)
        let distances = layout.pieces.map { piece in
          let rect = piece.frame
          return hypot(max(rect.minX - point.x, 0, point.x - rect.maxX),
                       max(rect.minY - point.y, 0, point.y - rect.maxY))
        }
        let nearest = distances.indices.min { distances[$0] < distances[$1] }!
        let expected = distances[nearest] < 7 ? layout.pieces[nearest].id : nil
        XCTAssertEqual(layout.piece(at: point)?.id, expected)
      }
    }
  }

  func testFindsThePieceUnderThePointer() {
    add("a", "b")
    let frame = flow().pieces[1].frame

    XCTAssertEqual(flow().piece(at: CGPoint(x: frame.midX, y: frame.midY))?.id, id("b"))
    XCTAssertNil(flow().piece(at: CGPoint(x: frame.maxX + 60, y: frame.midY)))
  }
}

import SwiftUI

// Symbols of the queue window, drawn on a 20-point grid. Small bars stand for pieces, so the
// separator symbols look like the gap they make.
struct QueueGlyph: View {
  enum Kind {
    case autoSplit
    case trash
    case order
    case repeats
    case undo
    case remove
    case comma
    case space
    case tab
    case newline
    case joined
    case pasteAll
  }

  let kind: Kind
  var size: CGFloat = 20
  var lineWidth: CGFloat = 1.5

  var body: some View {
    Canvas { context, _ in
      context.scaleBy(x: size / 20, y: size / 20)
      for bar in bars {
        context.fill(Path(roundedRect: bar, cornerRadius: bar.height / 2), with: .foreground)
      }
      context.stroke(
        strokes,
        with: .foreground,
        style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round, lineJoin: .round)
      )
    }
    .frame(width: size, height: size)
    .accessibilityHidden(true)
  }

  private var strokeWidth: CGFloat {
    switch kind {
    case .comma: 1.9
    case .space, .tab, .newline: 1.35
    default: lineWidth
    }
  }

  private var bars: [CGRect] {
    switch kind {
    case .comma: [bar(1.8, 8.6, 5.4), bar(13, 8.6, 5.4)]
    case .space: [bar(1.6, 7.6, 5.2), bar(13.2, 7.6, 5.2)]
    case .tab: [bar(1, 8.6, 4.2), bar(15.4, 8.6, 4.2)]
    case .newline: [bar(2.4, 4.6, 9.4), bar(2.4, 12.4, 5.4)]
    case .joined: [bar(2.6, 8.6, 7), bar(10.4, 8.6, 7)]
    case .pasteAll: [bar(1.6, 3.9, 6.4), bar(1.6, 8.6, 6.4), bar(1.6, 13.3, 6.4)]
    default: []
    }
  }

  private func bar(_ left: CGFloat, _ top: CGFloat, _ width: CGFloat) -> CGRect {
    CGRect(x: left, y: top, width: width, height: 2.8)
  }

  private var strokes: Path {
    Path { path in
      switch kind {
      case .autoSplit:
        path.line((2, 7.5), (4.5, 10), (2, 12.5))
        for y: CGFloat in [5, 10, 15] {
          path.line((8, y), (17, y))
        }
      case .trash:
        path.line((3.5, 5.5), (16.5, 5.5))
        path.line((7.5, 5.5), (8, 3), (12, 3), (12.5, 5.5))
        path.line((5, 5.5), (6, 17), (14, 17), (15, 5.5))
        path.line((8.3, 8.5), (8.6, 14))
        path.line((11.7, 8.5), (11.4, 14))
      case .order:
        path.line((7, 15.5), (7, 4.5))
        path.line((4, 7.4), (7, 4.4), (10, 7.4))
        path.line((13, 4.5), (13, 15.5))
        path.line((10, 12.6), (13, 15.6), (16, 12.6))
      case .repeats:
        path.move(to: CGPoint(x: 4, y: 9.4))
        path.addArc(tangent1End: CGPoint(x: 4, y: 6), tangent2End: CGPoint(x: 6.6, y: 6), radius: 2.6)
        path.addLine(to: CGPoint(x: 16, y: 6))
        path.line((13.6, 3.5), (16.1, 6), (13.6, 8.5))
        path.move(to: CGPoint(x: 16, y: 10.6))
        path.addArc(tangent1End: CGPoint(x: 16, y: 14), tangent2End: CGPoint(x: 13.4, y: 14), radius: 2.6)
        path.addLine(to: CGPoint(x: 4, y: 14))
        path.line((6.4, 16.5), (3.9, 14), (6.4, 11.5))
      case .undo:
        path.line((7.3, 4.5), (4, 7.8), (7.3, 11.1))
        path.move(to: CGPoint(x: 4.3, y: 7.8))
        path.addLine(to: CGPoint(x: 11.5, y: 7.8))
        path.addArc(
          center: CGPoint(x: 11.5, y: 11.8), radius: 4,
          startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: false
        )
        path.addLine(to: CGPoint(x: 8.4, y: 15.8))
      case .remove:
        path.line((4.5, 4.5), (15.5, 15.5))
        path.line((15.5, 4.5), (4.5, 15.5))
      case .comma:
        path.move(to: CGPoint(x: 10.5, y: 10.3))
        path.addCurve(
          to: CGPoint(x: 9.1, y: 13.9),
          control1: CGPoint(x: 10.5, y: 12), control2: CGPoint(x: 10.1, y: 13)
        )
      case .space:
        path.line((7.4, 11.6), (7.4, 13.8), (12.6, 13.8), (12.6, 11.6))
      case .tab:
        path.line((7.4, 10), (12.8, 10))
        path.line((11.1, 8.1), (13, 10), (11.1, 11.9))
      case .newline:
        path.move(to: CGPoint(x: 14.6, y: 6))
        path.addArc(tangent1End: CGPoint(x: 17.2, y: 6), tangent2End: CGPoint(x: 17.2, y: 8.2), radius: 2.2)
        path.addArc(tangent1End: CGPoint(x: 17.2, y: 13.8), tangent2End: CGPoint(x: 15, y: 13.8), radius: 2.2)
        path.addLine(to: CGPoint(x: 11, y: 13.8))
        path.line((12.7, 12), (10.9, 13.8), (12.7, 15.6))
      case .joined:
        break
      case .pasteAll:
        // Every piece, into the insertion point.
        path.line((10.4, 10), (13.6, 10))
        path.line((12, 8.1), (13.9, 10), (12, 11.9))
        path.line((17.2, 4.6), (17.2, 15.4))
        path.line((15.9, 3.9), (17.2, 4.6), (18.5, 3.9))
        path.line((15.9, 16.1), (17.2, 15.4), (18.5, 16.1))
      }
    }
  }
}

private extension Path {
  mutating func line(_ points: (CGFloat, CGFloat)...) {
    addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
  }
}

extension QueueSeparatorChoice {
  // Nil for a custom separator, which shows its own text.
  var glyph: QueueGlyph.Kind? {
    switch self {
    case .comma: .comma
    case .space: .space
    case .tab: .tab
    case .newline: .newline
    case .none: .joined
    case .custom: nil
    }
  }
}

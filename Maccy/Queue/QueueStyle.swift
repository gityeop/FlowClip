import SwiftUI

struct QueuePalette {
  let isDark: Bool
  let hasIncreasedContrast: Bool

  private func ink(_ light: Double, _ dark: Double) -> Color {
    Color(white: isDark ? 1 : 0, opacity: isDark ? dark : light)
  }

  private static func rgb(_ red: Double, _ green: Double, _ blue: Double) -> Color {
    Color(red: red / 255, green: green / 255, blue: blue / 255)
  }

  var primary: Color { ink(0.86, 0.92) }
  var secondary: Color { hasIncreasedContrast ? ink(0.72, 0.78) : ink(0.52, 0.55) }
  var pasted: Color { hasIncreasedContrast ? ink(0.5, 0.52) : ink(0.27, 0.28) }
  var fill: Color { ink(0.065, 0.09) }
  var strongFill: Color { hasIncreasedContrast ? ink(0.4, 0.45) : ink(0.11, 0.16) }

  // Pink means one thing here: this is what gets pasted next.
  var next: Color {
    if hasIncreasedContrast {
      return Color(red: 0.76, green: 0.12, blue: 0.4)
    }
    return isDark ? Self.rgb(255, 95, 166) : Self.rgb(238, 74, 148)
  }

  var piece: Color { isDark ? Self.rgb(74, 74, 81) : .white }
  var pieceEdge: Color { isDark ? Color(white: 1, opacity: 0.08) : Color(white: 0, opacity: 0.08) }
  var pieceShadow: Color { Color(white: 0, opacity: isDark ? 0.3 : 0.12) }
  var badge: Color {
    isDark ? Self.rgb(208, 208, 214) : Self.rgb(72, 72, 78)
  }
  var badgeInk: Color { isDark ? Self.rgb(28, 28, 31) : .white }

  var window: Color {
    isDark ? Self.rgb(44, 44, 49) : Self.rgb(247, 247, 249)
  }
  var windowEdge: Color {
    hasIncreasedContrast ? ink(0.5, 0.5) : ink(0.04, 0.16)
  }
}

enum QueueMotion {
  static let duration = 0.34
  static let curve = UnitCurve.bezier(
    startControlPoint: UnitPoint(x: 0.22, y: 0.9), endControlPoint: UnitPoint(x: 0.28, y: 1)
  )

  static func settle(_ reduceMotion: Bool) -> Animation {
    reduceMotion ? .linear(duration: 0.01) : .timingCurve(0.22, 0.9, 0.28, 1, duration: 0.36)
  }
  static func spring(_ reduceMotion: Bool) -> Animation {
    reduceMotion ? .linear(duration: 0.01) : .timingCurve(0.3, 1.5, 0.5, 1, duration: 0.26)
  }

  static func pieceTransition(_ reduceMotion: Bool) -> AnyTransition {
    guard !reduceMotion else {
      return .opacity.animation(.linear(duration: 0.12))
    }
    return .asymmetric(
      insertion: .modifier(
        active: PieceAppearance(opacity: 0, scale: 0.96, offset: 7, blur: 3),
        identity: PieceAppearance()
      ).animation(.timingCurve(0.22, 0.9, 0.28, 1, duration: 0.3).delay(0.04)),
      removal: .modifier(
        active: PieceAppearance(opacity: 0, scale: 0.82, blur: 4),
        identity: PieceAppearance()
      ).animation(.easeOut(duration: 0.17))
    )
  }

  private struct PieceAppearance: ViewModifier {
    var opacity: Double = 1
    var scale: CGFloat = 1
    var offset: CGFloat = 0
    var blur: CGFloat = 0

    func body(content: Content) -> some View {
      content.opacity(opacity).scaleEffect(scale).offset(y: offset).blur(radius: blur)
    }
  }
}

// Liquid Glass where the system has it, the system blur before that, and a solid
// background when the user asked for less transparency.
struct QueueWindowBackground: View {
  static let cornerRadius: CGFloat = 18

  let palette: QueuePalette
  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

  private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous) }

  var body: some View {
    Group {
      if reduceTransparency {
        shape.fill(palette.window)
      } else if #available(macOS 26.0, *) {
        // Laid over the glass instead of tinting it, because the tint fades while another app is active.
        shape.fill(palette.window.opacity(0.76))
          .background(Color.clear.glassEffect(.regular, in: shape))
      } else {
        VisualEffectView()
          .overlay(palette.window.opacity(palette.isDark ? 0.86 : 0.7))
          .clipShape(shape)
      }
    }
    .overlay(shape.strokeBorder(palette.windowEdge, lineWidth: 0.5))
  }
}

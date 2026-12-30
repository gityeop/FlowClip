import Defaults
import SwiftUI

struct QueueContentView: View {
  static let coordinateSpace = "queue-window"

  let model: QueueWindowModel
  let onHeightChange: (CGFloat) -> Void

  @State private var queue = QueueClipboard.shared
  // Read here so the window redraws when any of them changes.
  @Default(.queuePasteLifo) private var newestFirst
  @Default(.queueCyclePaste) private var repeats
  @Default(.queueSeparator) private var separator
  @Default(.customQueueSeparator) private var customSeparator

  @Environment(\.colorScheme) private var colorScheme
  @Environment(\.colorSchemeContrast) private var contrast
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  private var palette: QueuePalette {
    QueuePalette(isDark: colorScheme == .dark, hasIncreasedContrast: contrast == .increased)
  }

  var body: some View {
    GeometryReader { proxy in
      content(width: proxy.size.width)
    }
    .background(QueueWindowBackground(palette: palette))
    .coordinateSpace(name: Self.coordinateSpace)
  }

  private var arrangement: QueueArrangement {
    _ = (newestFirst, repeats, separator, customSeparator)
    return queue.arrangement
  }

  private func content(width: CGFloat) -> some View {
    let arrangement = arrangement
    let shown = model.shown(arrangement)
    let flow = QueueFlow(shown, width: width, maximumHeight: model.maximumHeight)
    let isPreview = shown != arrangement
    // Never shrink away from a pointer that is still removing pieces.
    let heldHeight = model.hold.map { QueueWindowModel.removeButtonFrame($0.removeButton).maxY } ?? 0

    return ZStack(alignment: .topLeading) {
      QueueHeaderView(model: model, palette: palette)
        .frame(height: QueueFlow.headerHeight)

      // Discard the whole list on Clear before the viewport shrinks and clips outgoing pieces.
      ZStack(alignment: .topLeading) {
        QueuePiecesView(
          flow: flow,
          arrangement: shown,
          model: model,
          palette: palette
        )
        .frame(height: flow.viewportHeight)
        .offset(y: QueueFlow.headerHeight)
        .opacity(isPreview ? 0.62 : 1)
        .animation(.linear(duration: 0.18), value: isPreview)

        if flow.hasFooter, let ghost = flow.ghost, let returning = shown.returning {
          QueueGhostView(item: returning, size: ghost.size, palette: palette)
            .offset(x: ghost.minX, y: ghost.minY)
            .opacity(isPreview ? 0.62 : 1)
            .transition(.opacity.animation(.linear(duration: 0.2)))
            .accessibilityHidden(true)
        }
      }
      .id(queue.clearGeneration)
      .transition(.identity)

      pasteAllButton(isEnabled: !arrangement.bulk.isEmpty)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)

      if let center = model.removeButtonCenter(in: flow), let hovered = model.hoveredItem {
        QueueRemoveButton(center: center, palette: palette) {
          remove(hovered, from: flow)
        }
      }
    }
    .frame(width: width, alignment: .topLeading)
    .frame(maxHeight: .infinity, alignment: .top)
    .background {
      QueuePointerTracker { point in
        model.pointerMoved(to: point, in: flow)
      }
    }
    .onChange(of: max(flow.windowHeight, heldHeight), initial: true) { _, height in
      onHeightChange(height)
    }
  }

  private func pasteAllButton(isEnabled: Bool) -> some View {
    Button {
      QueueClipboardManager.shared.pasteAll()
      model.pressed(.pasteAll)
    } label: {
      QueueGlyph(kind: .pasteAll)
        .foregroundStyle(model.previewedControl == .pasteAll && isEnabled ? palette.next : palette.secondary)
        .frame(width: QueueFlow.pasteAllSize, height: QueueFlow.pasteAllSize)
        .background {
          Circle()
            .fill(palette.piece)
            .shadow(color: palette.isDark ? .clear : palette.pieceShadow, radius: 1.25, y: 1)
            .overlay(Circle().strokeBorder(palette.pieceEdge, lineWidth: 0.5))
        }
        .contentShape(Circle())
    }
    .buttonStyle(QueuePressStyle())
    .queueControl(.pasteAll, name: FlowClipStrings.queuePasteAll, model: model)
    .disabled(!isEnabled)
    .opacity(isEnabled ? 1 : 0.45)
    .padding(.trailing, QueueFlow.pasteAllInset.width)
    .padding(.bottom, QueueFlow.pasteAllInset.height)
  }

  private func remove(_ id: UUID, from flow: QueueFlow) {
    if NSEvent.modifierFlags.contains(.option) {
      queue.clearWithUndo()
      return
    }
    model.removed(id, from: flow)
    queue.removeWithUndo(id: id)
  }
}

private struct QueueRemoveButton: View {
  let center: CGPoint
  let palette: QueuePalette
  let action: () -> Void

  @State private var isVisible = false
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    let frame = QueueWindowModel.removeButtonFrame(center)

    Button(action: action) {
      Circle()
        .fill(palette.badge)
        .shadow(color: .black.opacity(0.22), radius: 2, y: 1)
        .overlay {
          QueueGlyph(kind: .remove, size: 8, lineWidth: 2.4)
            .foregroundStyle(palette.badgeInk)
        }
        .frame(width: QueueWindowModel.removeButtonSize, height: QueueWindowModel.removeButtonSize)
        .offset(x: center.x - frame.midX)
        .frame(width: frame.width, height: frame.height)
        .contentShape(Rectangle())
    }
    .buttonStyle(QueueRemoveStyle())
    .help(FlowClipStrings.queueRemove)
    .opacity(isVisible ? 1 : 0)
    .scaleEffect(isVisible || reduceMotion ? 1 : 0.55)
    .offset(x: frame.minX, y: frame.minY)
    .onAppear {
      withAnimation(QueueMotion.spring(reduceMotion).speed(1.6)) {
        isVisible = true
      }
    }
    // Every piece offers the same action to VoiceOver.
    .accessibilityHidden(true)
  }
}

private struct QueueRemoveStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .scaleEffect(configuration.isPressed ? 0.86 : 1)
      .animation(.linear(duration: 0.05), value: configuration.isPressed)
  }
}

// Follows the pointer whether or not FlowClip is the active app, which SwiftUI's hover doesn't promise.
private struct QueuePointerTracker: NSViewRepresentable {
  let onMove: (CGPoint?) -> Void

  func makeNSView(context: Context) -> TrackingView {
    TrackingView()
  }

  func updateNSView(_ view: TrackingView, context: Context) {
    view.onMove = onMove
  }

  final class TrackingView: NSView {
    var onMove: ((CGPoint?) -> Void)?

    override var isFlipped: Bool { true }

    // One area for good: it follows the view's size, and replacing it would report the pointer as gone.
    override init(frame: NSRect) {
      super.init(frame: frame)
      addTrackingArea(NSTrackingArea(
        rect: .zero,
        options: [.activeAlways, .mouseMoved, .mouseEnteredAndExited, .inVisibleRect],
        owner: self
      ))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
      fatalError("init(coder:) is not supported")
    }

    override func mouseEntered(with event: NSEvent) { move(event) }
    override func mouseMoved(with event: NSEvent) { move(event) }
    override func mouseExited(with event: NSEvent) { onMove?(nil) }

    private func move(_ event: NSEvent) {
      onMove?(convert(event.locationInWindow, from: nil))
    }
  }
}

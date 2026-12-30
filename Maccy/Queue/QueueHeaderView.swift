import Defaults
import SwiftUI

struct QueueHeaderView: View {
  let model: QueueWindowModel
  let palette: QueuePalette

  @State private var queue = QueueClipboard.shared
  @Default(.queueAutoSplitText) private var autoSplit
  @Default(.queueCyclePaste) private var repeats
  @Default(.queueSeparator) private var separator
  @Default(.customQueueSeparator) private var customSeparator
  @Default(.queuePasteLifo) private var newestFirst
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    HStack(spacing: 0) {
      HStack(spacing: 1) {
        closeButton
        QueueIconButton(
          control: .autoSplit, glyph: .autoSplit, name: FlowClipStrings.queueAutoSplit, isOn: autoSplit,
          model: model, palette: palette
        ) {
          autoSplit.toggle()
        }
        if queue.canUndoRemoval {
          undoButton
        }
      }
      .frame(width: 82, alignment: .leading)

      GeometryReader { proxy in
        separators(availableWidth: proxy.size.width)
          .frame(maxWidth: .infinity, maxHeight: .infinity)
      }

      HStack(spacing: 1) {
        QueueIconButton(
          control: .order, glyph: .order, name: FlowClipStrings.queueOrder, model: model, palette: palette
        ) {
          queue.reverseOrder()
        }
        .accessibilityValue(newestFirst ? FlowClipStrings.queueNewestFirst : FlowClipStrings.queueOldestFirst)

        QueueIconButton(
          control: .repeats, glyph: .repeats, name: FlowClipStrings.queueRepeat, isOn: repeats,
          model: model, palette: palette
        ) {
          repeats.toggle()
        }

        Group {
          if !queue.items.isEmpty {
            QueueIconButton(
              control: .clear, glyph: .trash, name: FlowClipStrings.queueClear, model: model, palette: palette
            ) {
              queue.clearWithUndo()
            }
            .transition(.identity)
          } else {
            Color.clear
          }
        }
        .frame(width: 26, height: 28)
      }
      .frame(width: 82, alignment: .trailing)
    }
    .padding(.leading, 7)
    .padding(.trailing, 9)
    .frame(height: 42)
    .frame(maxHeight: .infinity, alignment: .top)
    .background(QueueWindowDragHandleView())
    .animation(QueueMotion.spring(reduceMotion), value: queue.canUndoRemoval)
  }

  private var closeButton: some View {
    Button {
      AppState.shared.appDelegate?.queuePanel.close()
    } label: {
      Circle()
        .fill(model.isPointerInside ? Color(red: 1, green: 95 / 255, blue: 87 / 255) : palette.strongFill)
        .frame(width: 13, height: 13)
        .overlay {
          QueueGlyph(kind: .remove, size: 7, lineWidth: 3)
            .foregroundStyle(.black.opacity(0.55))
            .opacity(model.hoveredControl == .close ? 1 : 0)
        }
        .frame(width: 28, height: 28)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .queueControl(.close, name: FlowClipStrings.queueClose, model: model)
    .animation(.linear(duration: 0.12), value: model.isPointerInside)
  }

  private var undoButton: some View {
    QueueIconButton(
      control: .undo, glyph: .undo, name: FlowClipStrings.queueUndo, isProminent: true,
      model: model, palette: palette
    ) {
      queue.undoRemoval()
    }
    // Only heard while this panel has the keyboard, so ⌘Z in other apps stays theirs.
    .keyboardShortcut("z", modifiers: .command)
    .transition(reduceMotion ? .opacity : .scale(scale: 0.5).combined(with: .opacity))
  }

  private var choices: [QueueSeparatorChoice] {
    QueueSeparatorChoice.builtIn + (QueueSeparatorChoice.customValue == nil ? [] : [.custom])
  }

  private func separators(availableWidth: CGFloat) -> some View {
    let choices = choices
    let selection = QueueSeparatorChoice(QueueSeparator.currentValue)
    // A custom separator gets a segment of its own without making the control wider.
    let width = min(5 * 36, availableWidth - 4) / CGFloat(choices.count)

    return HStack(spacing: 0) {
      ForEach(choices, id: \.self) { choice in
        Button {
          choice.select()
          model.pressed(.separator(choice))
        } label: {
          segmentLabel(choice)
            .foregroundStyle(
              choice == selection || model.hoveredControl == .separator(choice) ? palette.primary : palette.secondary
            )
            .frame(width: width, height: 25)
            .contentShape(Rectangle())
        }
        .buttonStyle(QueuePressStyle())
        .queueControl(.separator(choice), name: choice.name, model: model)
        .accessibilityAddTraits(choice == selection ? .isSelected : [])
      }
    }
    .background(alignment: .leading) {
      RoundedRectangle(cornerRadius: 7)
        .fill(palette.piece)
        .shadow(color: palette.isDark ? .clear : palette.pieceShadow, radius: 1.25, y: 1)
        .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(palette.pieceEdge, lineWidth: 0.5))
        .frame(width: width, height: 25)
        .offset(x: CGFloat(choices.firstIndex(of: selection) ?? 0) * width)
        .animation(QueueMotion.settle(reduceMotion), value: selection)
    }
    .padding(2)
    .background(palette.fill, in: RoundedRectangle(cornerRadius: 9))
    .accessibilityElement(children: .contain)
    .accessibilityLabel(FlowClipStrings.queueSeparator)
  }

  @ViewBuilder
  private func segmentLabel(_ choice: QueueSeparatorChoice) -> some View {
    if let glyph = choice.glyph {
      QueueGlyph(kind: glyph)
    } else {
      Text(verbatim: QueueSeparator.visiblePreview(for: choice.value, maxLength: 3))
        .font(.system(size: 11, weight: .semibold, design: .monospaced))
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .padding(.horizontal, 2)
    }
  }
}

struct QueueIconButton: View {
  let control: QueueWindowModel.Control
  let glyph: QueueGlyph.Kind
  let name: String
  var isOn = false
  var isProminent = false
  let model: QueueWindowModel
  let palette: QueuePalette
  let action: () -> Void

  private var isHovered: Bool { model.hoveredControl == control }

  var body: some View {
    Button {
      action()
      model.pressed(control)
    } label: {
      QueueGlyph(kind: glyph)
        .foregroundStyle(isOn || isHovered || isProminent ? palette.primary : palette.secondary)
        .frame(width: 26, height: 28)
        .background(isOn || isHovered ? palette.fill : .clear, in: RoundedRectangle(cornerRadius: 8))
        .contentShape(Rectangle())
    }
    .buttonStyle(QueuePressStyle())
    .queueControl(control, name: name, model: model)
    .accessibilityAddTraits(isOn ? .isSelected : [])
    .animation(.linear(duration: 0.12), value: isHovered)
  }
}

struct QueuePressStyle: ButtonStyle {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .opacity(configuration.isPressed && reduceMotion ? 0.6 : 1)
      .scaleEffect(configuration.isPressed && !reduceMotion ? 0.9 : 1)
      .animation(.linear(duration: 0.08), value: configuration.isPressed)
  }
}

extension View {
  // Names a control and tells the model where it is, so hovering works while another app is active.
  func queueControl(_ control: QueueWindowModel.Control, name: String, model: QueueWindowModel) -> some View {
    self
      .help(name)
      .accessibilityLabel(name)
      .onGeometryChange(for: CGRect.self) { proxy in
        proxy.frame(in: .named(QueueContentView.coordinateSpace))
      } action: { frame in
        model.controlFrames[control] = frame
      }
      .onDisappear {
        model.controlFrames[control] = nil
      }
  }
}

private struct QueueWindowDragHandleView: NSViewRepresentable {
  func makeNSView(context: Context) -> QueueWindowDragHandleNSView {
    QueueWindowDragHandleNSView()
  }

  func updateNSView(_ nsView: QueueWindowDragHandleNSView, context: Context) {}
}

private final class QueueWindowDragHandleNSView: NSView {
  override func mouseDown(with event: NSEvent) {
    window?.performDrag(with: event)
  }
}

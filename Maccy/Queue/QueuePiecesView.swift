import SwiftUI

// The pieces themselves: click to continue from one, drag to reorder.
struct QueuePiecesView: View {
  private static let viewport = "queue-viewport"
  // Long enough for a dragged piece's neighbours to get out of the way before the next swap.
  private static let swapInterval: TimeInterval = 0.26

  let flow: QueueFlow
  let arrangement: QueueArrangement
  let model: QueueWindowModel
  let palette: QueuePalette

  @State private var queue = QueueClipboard.shared
  @State private var lastSwap: (item: UUID, date: Date)?
  @State private var isShowingAddedItem = false
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  private struct BulkPreview: Equatable {
    let ids: Set<UUID>
    let first: UUID?
    let last: UUID?

    init(_ items: [QueueClipboard.QueueItem]) {
      ids = Set(items.map(\.id))
      first = items.first?.id
      last = items.last?.id
    }
  }

  var body: some View {
    let bulk = BulkPreview(model.previewedControl == .pasteAll ? arrangement.bulk : [])
    let reduceMotion = reduceMotion
    let range = flow.renderRange(offset: model.scrollOffset)
    let limitToViewport = flow.hasFooter && !NSWorkspace.shared.isVoiceOverEnabled
    // ScrollViewReader needs its targets mounted even when they are far away.
    let nextID = arrangement.next?.id
    let addedID = queue.lastAddedID
    let draggedID = model.drag?.item
    let pieces = limitToViewport ? flow.pieces.filter { piece in
      range.overlaps(piece.frame.minY...piece.frame.maxY)
        || piece.id == nextID || piece.id == addedID || piece.id == draggedID
    } : flow.pieces
    let marks = limitToViewport ? flow.marks.filter { mark in
      range.overlaps(mark.frame.minY...mark.frame.maxY)
    } : flow.marks

    ScrollViewReader { scroller in
      ScrollView {
        QueueFlowLayout(height: flow.contentHeight) {
          ForEach(marks) { mark in
            markView(mark, bulk: bulk)
              .layoutValue(key: QueueFlowLayout.Frame.self, value: mark.frame)
              .transition(.opacity.animation(.linear(duration: 0.12)))
          }

          ForEach(pieces) { piece in
            pieceView(piece, bulk: bulk)
              .layoutValue(key: QueueFlowLayout.Frame.self, value: piece.frame)
              .transition(QueueMotion.pieceTransition(reduceMotion))
              .id(piece.id)
          }

          if !flow.hasFooter, let ghost = flow.ghost, let returning = arrangement.returning {
            QueueGhostView(item: returning, size: ghost.size, palette: palette)
              .layoutValue(key: QueueFlowLayout.Frame.self, value: ghost)
              .transition(QueueMotion.pieceTransition(reduceMotion))
              .accessibilityHidden(true)
          }

          if flow.pieces.isEmpty {
            emptyView
              .layoutValue(key: QueueFlowLayout.Frame.self, value: Self.emptyFrame)
              .transition(.opacity.animation(.linear(duration: 0.2)))
          }
        }
        .overlay(alignment: .topLeading) {
          draggedPiece
        }
        .animation(QueueMotion.settle(reduceMotion), value: flow)
        .animation(.linear(duration: 0.12), value: bulk)
        .keyframeAnimator(initialValue: CGFloat.zero, trigger: queue.refusals) { content, offset in
          content.offset(x: reduceMotion ? 0 : offset)
        } keyframes: { _ in
          LinearKeyframe(-5, duration: 0.065)
          LinearKeyframe(4, duration: 0.065)
          LinearKeyframe(-2, duration: 0.065)
          LinearKeyframe(0, duration: 0.065)
        }
        .onGeometryChange(for: CGFloat.self) { proxy in
          -proxy.frame(in: .named(Self.viewport)).minY
        } action: { offset in
          model.scrollOffset = offset
        }
      }
      .coordinateSpace(name: Self.viewport)
      .scrollIndicators(.never)
      .scrollBounceBehavior(.basedOnSize)
      .mask(fade)
      .onChange(of: arrangement.next?.id) { _, _ in
        scrollToNext(scroller)
      }
      .onChange(of: queue.lastAddedID) { _, added in
        show(added, scroller: scroller)
      }
      .onAppear {
        scrollToNext(scroller)
      }
    }
    .accessibilityElement(children: .contain)
    .accessibilityLabel(FlowClipStrings.queue)
  }

  // MARK: - Pieces

  private func phase(of piece: QueueFlow.Piece, bulk: BulkPreview) -> QueuePieceView.Phase {
    if piece.item.isPasted {
      return .pasted
    }
    if !bulk.ids.isEmpty {
      return bulk.ids.contains(piece.id) ? .next : .leftOut
    }
    return piece.id == arrangement.next?.id ? .next : .waiting
  }

  private func pieceView(_ piece: QueueFlow.Piece, bulk: BulkPreview) -> some View {
    let phase = phase(of: piece, bulk: bulk)
    // The remove button was left where the pointer is, so point out which piece it means.
    let isRemovalTarget = model.hold != nil && model.hoveredItem == piece.id

    return QueuePieceView(piece: piece, phase: phase, palette: palette)
      .brightness(isRemovalTarget ? (palette.isDark ? 0.12 : -0.08) : 0)
      .opacity(model.drag?.item == piece.id ? 0 : 1)
      .onTapGesture {
        queue.startPasting(from: piece.id)
      }
      .gesture(dragGesture(piece), including: piece.item.isPasted ? .subviews : .all)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(piece.item.content.kind == .image ? FlowClipStrings.kindImage : piece.item.content.text)
      .accessibilityValue(value(of: piece))
      .accessibilityAddTraits(.isButton)
      .accessibilityHint(FlowClipStrings.queuePasteFromHere)
      .accessibilityAction {
        queue.startPasting(from: piece.id)
      }
      .accessibilityAction(named: FlowClipStrings.queueRemove) {
        queue.removeWithUndo(id: piece.id)
      }
      .accessibilityAction(named: FlowClipStrings.queueMoveEarlier) {
        moveByOne(piece, by: -1)
      }
      .accessibilityAction(named: FlowClipStrings.queueMoveLater) {
        moveByOne(piece, by: 1)
      }
  }

  private func value(of piece: QueueFlow.Piece) -> String {
    if piece.item.isPasted {
      return FlowClipStrings.queuePasted
    }
    return piece.id == arrangement.next?.id ? FlowClipStrings.queueNext : ""
  }

  private func markView(_ mark: QueueFlow.Mark, bulk: BulkPreview) -> some View {
    let isComma = mark.text == ","

    return Text(verbatim: mark.text)
      .font(.system(size: isComma ? 19 : QueuePieceMetrics.markFontSize, weight: .semibold))
      .fixedSize()
      .foregroundStyle(isPasted(mark, bulk: bulk) ? palette.next : palette.secondary)
      .padding(.leading, isComma ? 3 : 0)
      // A comma hangs below the middle of the line, as it does in text.
      .frame(width: mark.frame.width, height: isComma ? 20 : mark.frame.height, alignment: isComma ? .leading : .center)
      .frame(height: mark.frame.height, alignment: .bottom)
      .accessibilityHidden(true)
  }

  // "Paste all" puts separators between the pieces it pastes, and after the last one when repeating.
  private func isPasted(_ mark: QueueFlow.Mark, bulk: BulkPreview) -> Bool {
    guard let piece = mark.id.piece, bulk.ids.contains(piece) else {
      return false
    }
    return mark.id.isLeading ? piece != bulk.first : piece != bulk.last || arrangement.repeats
  }

  private static let emptyFrame = CGRect(
    x: QueueFlow.horizontalInset, y: 4, width: 48, height: QueuePieceMetrics.minimumHeight
  )

  // An empty place for a piece, with the key that fills it.
  private var emptyView: some View {
    Text(verbatim: "⌘C")
      .font(.system(size: QueuePieceMetrics.fontSize, weight: .medium))
      .foregroundStyle(palette.secondary)
      .frame(width: Self.emptyFrame.width, height: Self.emptyFrame.height)
      .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(palette.strongFill, lineWidth: 1))
      .accessibilityLabel(FlowClipStrings.queueEmpty)
  }

  // MARK: - Scrolling

  private var fade: some View {
    let hidden = flow.contentHeight - flow.viewportHeight - model.scrollOffset

    return VStack(spacing: 0) {
      LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
        .frame(height: min(16, max(0, model.scrollOffset)))
      Color.black
      LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
        .frame(height: min(22, max(0, hidden)))
    }
  }

  // A long animated jump would construct every intermediate row just to scroll past it.
  private func scrollAnimation(to id: UUID) -> Animation? {
    guard let frame = flow.frame(of: id),
          flow.renderRange(offset: model.scrollOffset).overlaps(frame.minY...frame.maxY) else { return nil }
    return QueueMotion.settle(reduceMotion)
  }

  private func scrollToNext(_ scroller: ScrollViewProxy) {
    guard !isShowingAddedItem, model.drag == nil, let next = queue.arrangement.next?.id else {
      return
    }
    withAnimation(scrollAnimation(to: next)) {
      scroller.scrollTo(next, anchor: UnitPoint(x: 0.5, y: 0.2))
    }
  }

  // Shows what was just copied, then goes back to what is pasted next.
  private func show(_ added: UUID?, scroller: ScrollViewProxy) {
    guard let added else {
      return
    }
    isShowingAddedItem = true
    withAnimation(scrollAnimation(to: added)) {
      scroller.scrollTo(added, anchor: .bottom)
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) {
      guard queue.lastAddedID == added else {
        return
      }
      isShowingAddedItem = false
      scrollToNext(scroller)
    }
  }

  // MARK: - Reordering

  // Follows the pointer above the pieces while its own place stays empty.
  @ViewBuilder
  private var draggedPiece: some View {
    if let drag = model.drag, let piece = flow.pieces.first(where: { $0.id == drag.item }) {
      QueuePieceView(piece: piece, phase: phase(of: piece, bulk: BulkPreview([])), palette: palette, isLifted: !drag.isSettling)
        .offset(x: drag.origin.x, y: drag.origin.y)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
  }

  private func dragGesture(_ piece: QueueFlow.Piece) -> some Gesture {
    DragGesture(minimumDistance: 5, coordinateSpace: .named(QueueContentView.coordinateSpace))
      .onChanged { value in
        let point = model.contentPoint(value.location)
        if model.drag?.item != piece.id || model.drag?.isSettling == true {
          let start = model.contentPoint(value.startLocation)
          model.drag = .init(
            item: piece.id,
            grip: CGSize(width: start.x - piece.frame.minX, height: start.y - piece.frame.minY),
            origin: piece.frame.origin
          )
        }
        if let grip = model.drag?.grip {
          model.drag?.origin = CGPoint(x: point.x - grip.width, y: point.y - grip.height)
        }
        reorder(piece.id, at: point)
      }
      .onEnded { _ in
        settle(piece.id)
      }
  }

  private func reorder(_ id: UUID, at point: CGPoint) {
    let last = flow.pieces.last { $0.id != id }
    if let last, !last.item.isPasted, point.y > last.frame.maxY + 8, flow.pieces.last?.id != id {
      swap(with: last.id) { queue.moveToEnd(itemWithID: id) }
      return
    }

    guard let target = flow.pieces.first(where: { $0.id != id && $0.frame.contains(point) }),
          !target.item.isPasted else {
      return
    }
    swap(with: target.id) { queue.move(itemWithID: id, beforeItemWithID: target.id) }
  }

  // Pieces have different sizes, so a swap can put the same neighbour under the pointer again.
  private func swap(with target: UUID, _ action: () -> Void) {
    if let lastSwap, lastSwap.item == target, Date().timeIntervalSince(lastSwap.date) < Self.swapInterval {
      return
    }
    lastSwap = (target, Date())
    action()
  }

  private func settle(_ id: UUID) {
    lastSwap = nil
    guard let place = flow.frame(of: id) else {
      model.drag = nil
      return
    }
    withAnimation(QueueMotion.settle(reduceMotion)) {
      model.drag?.origin = place.origin
      model.drag?.isSettling = true
    } completion: {
      if model.drag?.isSettling == true {
        model.drag = nil
      }
    }
  }

  private func moveByOne(_ piece: QueueFlow.Piece, by step: Int) {
    guard let index = queue.items.firstIndex(where: { $0.id == piece.id }),
          queue.items.indices.contains(index + step) else {
      return
    }
    queue.move(itemWithID: piece.id, beforeItemWithID: queue.items[index + step].id)
  }
}

// Puts every subview exactly where the flow says, so moves can be animated.
private struct QueueFlowLayout: Layout {
  struct Frame: LayoutValueKey {
    static let defaultValue = CGRect.zero
  }

  let height: CGFloat

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    CGSize(width: proposal.width ?? 0, height: height)
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    for subview in subviews {
      let frame = subview[Frame.self]
      subview.place(
        at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
        proposal: ProposedViewSize(frame.size)
      )
    }
  }
}

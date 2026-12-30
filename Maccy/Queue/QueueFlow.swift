import AppKit

// Where everything in the queue window goes. Pieces run like text, and the gap between two
// pieces is the separator: a comma, a space, a tab stop, a real line break or nothing.
struct QueueFlow: Equatable {
  struct Piece: Equatable, Identifiable {
    enum Shape: Equatable {
      case regular
      case compact
      // Nothing between the pieces, so they touch.
      case joined(isFirst: Bool)
    }

    let item: QueueClipboard.QueueItem
    let shape: Shape
    var frame: CGRect
    var id: UUID { item.id }
  }

  struct Mark: Equatable, Identifiable {
    struct ID: Hashable {
      let piece: UUID?
      let isLeading: Bool
    }

    // The piece this mark sits next to. Nil for the one that comes around again.
    let id: ID
    let text: String
    var frame: CGRect
  }

  static let headerHeight: CGFloat = 44
  static let horizontalInset: CGFloat = 16
  static let bottomInset: CGFloat = 16
  static let footerHeight: CGFloat = 46
  static let pasteAllSize: CGFloat = 32
  static let pasteAllInset = CGSize(width: 12, height: 10)

  private static let topInset: CGFloat = 4

  private(set) var pieces: [Piece] = []
  private var maxHalfHeight: CGFloat = 0
  private(set) var marks: [Mark] = []
  // The first item again, after the last one, when the queue repeats.
  private(set) var ghost: CGRect?
  // The content didn't fit, so the bottom row stays in place below the scrolling pieces.
  private(set) var hasFooter = false
  // Everything, without scrolling.
  private(set) var naturalHeight: CGFloat = 0
  private(set) var windowHeight: CGFloat = 0
  private(set) var contentHeight: CGFloat = 0

  var viewportHeight: CGFloat {
    max(0, windowHeight - Self.headerHeight - (hasFooter ? Self.footerHeight : 0))
  }

  init(_ arrangement: QueueArrangement, width: CGFloat, maximumHeight: CGFloat) {
    let gap = Gap(arrangement.separator)
    let lineWidth = width - 2 * Self.horizontalInset
    var line = Line(gap: gap, width: lineWidth)

    pieces.reserveCapacity(arrangement.items.count)
    for (index, item) in arrangement.items.enumerated() {
      let size = QueuePieceMetrics.size(of: item.content, isCompact: gap.breaksLine, maximumWidth: line.pieceWidth)
      maxHalfHeight = max(maxHalfHeight, size.height / 2)
      let isFollowed = arrangement.isFollowedBySeparator(at: index)
      let leading = index > 0 ? gap.leadingMark : nil
      let placed = line.place(size, leading: leading, trailing: isFollowed ? gap.trailingMark : nil)
      let shape: Piece.Shape = gap.isEmpty ? .joined(isFirst: index == 0) : gap.breaksLine ? .compact : .regular
      pieces.append(Piece(item: item, shape: shape, frame: placed.piece))
      append(placed, gap: gap, piece: item.id)
    }

    if let returning = arrangement.returning {
      let size = QueuePieceMetrics.ghostSize(of: returning.content, maximumWidth: line.pieceWidth)
      let placed = line.place(size, leading: gap.leadingMark, trailing: nil)
      ghost = placed.piece
      append(placed, gap: gap, piece: nil)
    }
    line.finish()

    if arrangement.items.isEmpty {
      line.height = QueuePieceMetrics.minimumHeight
    }
    apply(line.offsets, bottom: line.height)
    fit(maximumHeight: maximumHeight, width: width, bottomLine: line.lastLine)
  }

  private mutating func append(_ placed: Line.Placed, gap: Gap, piece: UUID?) {
    if let frame = placed.leading, let text = gap.leadingMark?.text {
      marks.append(Mark(id: .init(piece: piece, isLeading: true), text: text, frame: frame))
    }
    if let frame = placed.trailing, let text = gap.trailingMark?.text {
      marks.append(Mark(id: .init(piece: piece, isLeading: false), text: text, frame: frame))
    }
  }

  // Lines are centred vertically, which is only known once each line is complete.
  private mutating func apply(_ offsets: [CGFloat], bottom: CGFloat) {
    func placed(_ frame: CGRect) -> CGRect {
      // Until now minY held the line number.
      let line = Int(frame.minY)
      return CGRect(
        x: frame.minX + Self.horizontalInset,
        y: Self.topInset + offsets[line] - frame.height / 2,
        width: frame.width,
        height: frame.height
      )
    }
    for index in pieces.indices { pieces[index].frame = placed(pieces[index].frame) }
    for index in marks.indices { marks[index].frame = placed(marks[index].frame) }
    ghost = ghost.map(placed)
    contentHeight = Self.topInset + bottom
  }

  private mutating func fit(maximumHeight: CGFloat, width: CGFloat, bottomLine: (end: CGFloat, top: CGFloat)) {
    // The paste-all button sits in the bottom corner. Make room if the last line reaches it.
    let buttonStart = width - Self.pasteAllInset.width - Self.pasteAllSize - 6
    let isBlocked = Self.horizontalInset + bottomLine.end > buttonStart
    let buttonRoom = isBlocked
      ? Self.pasteAllSize + Self.pasteAllInset.height + 6
      : Self.bottomInset

    naturalHeight = (Self.headerHeight + contentHeight + buttonRoom).rounded(.up)
    windowHeight = min(naturalHeight, maximumHeight)
    guard naturalHeight > maximumHeight else {
      return
    }

    hasFooter = true
    if let ghost {
      marks.removeAll { $0.id.piece == nil }
      self.ghost = CGRect(
        x: Self.horizontalInset,
        y: windowHeight - Self.footerHeight + (Self.footerHeight - ghost.height) / 2,
        width: min(ghost.width, buttonStart - Self.horizontalInset),
        height: ghost.height
      )
    }
    contentHeight = (pieces.map(\.frame.maxY).max() ?? 0) + 6
  }

  // MARK: - Finding things

  // The piece at a point, or one close enough to be meant.
  func piece(at point: CGPoint, tolerance: CGFloat = 7) -> Piece? {
    // Rows share a vertical centre. Skip rows that cannot intersect the pointer's reach.
    let reach = maxHalfHeight + tolerance
    var lower = 0
    var upper = pieces.count
    while lower < upper {
      let mid = (lower + upper) / 2
      if pieces[mid].frame.midY < point.y - reach {
        lower = mid + 1
      } else {
        upper = mid
      }
    }
    var closest: Piece?
    var distance = tolerance
    for piece in pieces[lower...] {
      let frame = piece.frame
      if frame.midY > point.y + reach { break }
      let candidate = hypot(
        max(frame.minX - point.x, 0, point.x - frame.maxX),
        max(frame.minY - point.y, 0, point.y - frame.maxY)
      )
      if candidate < distance {
        closest = piece
        distance = candidate
        if distance == 0 { break }
      }
    }
    return closest
  }

  // Keep half a viewport ready on either side while scrolling. The full flow
  // still determines the scroll extent, hit testing and reorder destinations.
  func renderRange(offset: CGFloat) -> ClosedRange<CGFloat> {
    let buffer = viewportHeight / 2
    return (offset - buffer)...(offset + viewportHeight + buffer)
  }

  func frame(of id: UUID) -> CGRect? {
    pieces.first { $0.id == id }?.frame
  }
}

// What stands between two pieces for a separator.
private struct Gap {
  struct Mark {
    let text: String
    let width: CGFloat
  }

  var spacing: CGFloat = 5
  var lineSpacing: CGFloat = 8
  var trailingMark: Mark?
  var leadingMark: Mark?
  var breaksLine = false
  var isGrid = false
  var isEmpty = false

  init(_ separator: String) {
    switch QueueSeparatorChoice(separator) {
    case .comma:
      trailingMark = Mark(text: ",", width: 10)
      spacing = separator == "," ? 1 : 5
    case .space:
      spacing = 13
    case .tab:
      isGrid = true
      spacing = 10
      lineSpacing = 9
    case .newline:
      breaksLine = true
      lineSpacing = 5
    case .none:
      isEmpty = true
      spacing = 1.5
      lineSpacing = 3
    case .custom:
      let lines = separator.components(separatedBy: "\n")
      trailingMark = Self.mark(lines[0])
      if lines.count > 1 {
        breaksLine = true
        leadingMark = Self.mark(lines[lines.count - 1])
        lineSpacing = 5 + CGFloat(lines.count - 2) * 12
      }
    }
  }

  private static func mark(_ text: String) -> Mark? {
    guard !text.isEmpty else {
      return nil
    }
    let trimmed = text.trimmingCharacters(in: .whitespaces)
    let visible = trimmed.isEmpty ? String(repeating: "␣", count: min(text.count, 4)) : trimmed
    let shown = QueueSeparator.visiblePreview(for: visible, maxLength: 12)
    return Mark(text: shown, width: QueuePieceMetrics.markWidth(shown))
  }
}

// Places pieces from left to right and starts a new line when one doesn't fit.
private struct Line {
  struct Placed {
    var leading: CGRect?
    var piece: CGRect
    var trailing: CGRect?
  }

  private static let markHeight: CGFloat = 26
  private static let columns: CGFloat = 3

  let gap: Gap
  let width: CGFloat
  var height: CGFloat = 0
  // Vertical centre of each line.
  private(set) var offsets: [CGFloat] = []
  private(set) var lastLine: (end: CGFloat, top: CGFloat) = (0, 0)

  private var cursor: CGFloat = 0
  private var lineHeight: CGFloat = 0
  private var isLineEmpty = true

  init(gap: Gap, width: CGFloat) {
    self.gap = gap
    self.width = width
  }

  private var columnWidth: CGFloat { (width - (Self.columns - 1) * gap.spacing) / Self.columns }

  var pieceWidth: CGFloat {
    if gap.isGrid {
      return columnWidth
    }
    return max(QueuePieceMetrics.maximumWidth, width - 40) - (gap.leadingMark?.width ?? 0)
  }

  mutating func place(_ size: CGSize, leading: Gap.Mark?, trailing: Gap.Mark?) -> Placed {
    let leadingWidth = leading.map { $0.width + 2 } ?? 0
    let trailingWidth = trailing?.width ?? 0
    let unitWidth = leadingWidth + size.width + trailingWidth

    if !isLineEmpty, gap.breaksLine || cursor + (gap.isGrid ? columnWidth : unitWidth) > width + 0.5 {
      finish()
    }
    isLineEmpty = false

    // The line number stands in for y until the line's height is known.
    let line = CGFloat(offsets.count)
    let start = cursor
    let placed = Placed(
      leading: leading.map { CGRect(x: start, y: line, width: $0.width, height: Self.markHeight) },
      piece: CGRect(origin: CGPoint(x: start + leadingWidth, y: line), size: size),
      trailing: trailing.map {
        CGRect(x: start + leadingWidth + size.width, y: line, width: $0.width, height: Self.markHeight)
      }
    )
    lineHeight = max(lineHeight, size.height)
    lastLine = (start + unitWidth, height)
    cursor += (gap.isGrid ? columnWidth : unitWidth) + gap.spacing
    return placed
  }

  mutating func finish() {
    guard !isLineEmpty else {
      return
    }
    let top = offsets.isEmpty ? 0 : height + gap.lineSpacing
    offsets.append(top + lineHeight / 2)
    height = top + lineHeight
    cursor = 0
    lineHeight = 0
    isLineEmpty = true
  }
}

enum QueuePieceMetrics {
  static let maximumWidth: CGFloat = 272
  static let minimumHeight: CGFloat = 30
  static let lineHeight: CGFloat = 18
  static let horizontalPadding: CGFloat = 11
  static let imageSize = CGSize(width: 56, height: 36)
  static let ghostImageWidth: CGFloat = 13 + 6 + 9
  static let iconWidth: CGFloat = 13
  static let iconSpacing: CGFloat = 6
  static let fontSize: CGFloat = 13
  static let kerning: CGFloat = -0.13
  static let markFontSize: CGFloat = 13

  private static let font = NSFont.systemFont(ofSize: fontSize, weight: .medium)
  private static let markFont = NSFont.systemFont(ofSize: markFontSize, weight: .semibold)

  static func size(of content: QueueItemContent, isCompact: Bool, maximumWidth: CGFloat) -> CGSize {
    guard content.kind != .image else {
      return CGSize(width: min(imageSize.width, maximumWidth), height: imageSize.height)
    }

    let icon = content.kind == .text ? 0 : iconWidth + iconSpacing
    let text = content.widestLine
    let isSingleLine = content.lineCount == 1
    let padding: CGFloat = isCompact && isSingleLine ? 4 : 5
    return CGSize(
      width: max(minimumHeight, min(text + icon + 2 * horizontalPadding, maximumWidth)),
      height: max(isCompact && isSingleLine ? 27 : minimumHeight, CGFloat(content.lineCount) * lineHeight + 2 * padding)
    )
  }

  // The returning item is always one line, led by the repeat symbol.
  static func ghostSize(of content: QueueItemContent, maximumWidth: CGFloat) -> CGSize {
    guard content.kind != .image else {
      return CGSize(width: ghostImageWidth + imageSize.width, height: imageSize.height)
    }
    let text = content.firstLineWidth
    return CGSize(
      width: min(text + iconWidth + iconSpacing + 2 * horizontalPadding, maximumWidth),
      height: minimumHeight
    )
  }

  static func markWidth(_ text: String) -> CGFloat {
    (text as NSString).size(withAttributes: [.font: markFont]).width.rounded(.up) + 9
  }

  static func textWidth(_ text: String) -> CGFloat {
    // One point to spare, so rounding never turns a fitting text into an ellipsis.
    (text as NSString).size(withAttributes: [.font: font, .kern: kerning]).width.rounded(.up) + 1
  }
}

extension QueueItemContent {
  var firstLine: String { text.components(separatedBy: "\n")[0] }
}

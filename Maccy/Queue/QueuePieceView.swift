import SwiftUI

struct QueuePieceView: View {
  enum Phase {
    case waiting
    case next
    case pasted
    // Not part of what's about to be pasted.
    case leftOut
  }

  let piece: QueueFlow.Piece
  let phase: Phase
  let palette: QueuePalette
  var isLifted = false

  private var shape: UnevenRoundedRectangle {
    switch piece.shape {
    case .joined(let isFirst):
      let leading: CGFloat = isFirst ? 9 : 3
      return UnevenRoundedRectangle(
        topLeadingRadius: leading, bottomLeadingRadius: leading, bottomTrailingRadius: 3, topTrailingRadius: 3
      )
    default:
      return UnevenRoundedRectangle(
        topLeadingRadius: 9, bottomLeadingRadius: 9, bottomTrailingRadius: 9, topTrailingRadius: 9
      )
    }
  }

  private var ink: Color {
    switch phase {
    case .next: .white
    case .pasted: palette.pasted
    case .waiting, .leftOut: palette.primary
    }
  }

  private var iconInk: Color {
    switch phase {
    case .next: .white.opacity(0.8)
    case .pasted: palette.pasted
    case .waiting, .leftOut: palette.secondary
    }
  }

  private var background: Color {
    switch phase {
    case .next: palette.next
    case .pasted: palette.fill
    case .waiting, .leftOut: palette.piece
    }
  }

  var body: some View {
    Group {
      if piece.item.content.kind == .image {
        image
      } else {
        text
      }
    }
    .frame(width: piece.frame.width, height: piece.frame.height)
    .contentShape(shape)
    .opacity(phase == .leftOut ? 0.35 : 1)
    .shadow(color: .black.opacity(isLifted ? 0.3 : 0), radius: isLifted ? 10 : 0, y: isLifted ? 7 : 0)
  }

  private var text: some View {
    HStack(spacing: QueuePieceMetrics.iconSpacing) {
      QueuePieceIcon(kind: piece.item.content.kind)
        .foregroundStyle(iconInk)
      QueuePieceText(text: piece.item.content.text)
        .foregroundStyle(ink)
    }
    .padding(.horizontal, QueuePieceMetrics.horizontalPadding)
    .frame(width: piece.frame.width, height: piece.frame.height, alignment: .leading)
    .background {
      shape
        .fill(background)
        .shadow(
          color: phase == .next
            ? Color(red: 180 / 255, green: 20 / 255, blue: 90 / 255, opacity: 0.35)
            : phase == .pasted || palette.isDark ? .clear : palette.pieceShadow,
          radius: phase == .next ? 1.5 : 1.25,
          y: 1
        )
      if phase != .next, phase != .pasted {
        shape.strokeBorder(palette.pieceEdge, lineWidth: 0.5)
      }
    }
  }

  private var image: some View {
    QueueThumbnail(item: piece.item.item)
      .frame(width: piece.frame.width, height: piece.frame.height)
      .clipShape(shape)
      .overlay(shape.strokeBorder(Color.black.opacity(0.14), lineWidth: 0.5))
      .opacity(phase == .pasted ? 0.4 : 1)
      .overlay {
        if phase == .next {
          shape
            .inset(by: -2.5)
            .strokeBorder(palette.next, lineWidth: 2.5)
        }
      }
  }
}

struct QueuePieceText: View {
  let text: String

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      ForEach(Array(text.components(separatedBy: "\n").enumerated()), id: \.offset) { _, line in
        Text(verbatim: line)
          .font(.system(size: QueuePieceMetrics.fontSize, weight: .medium))
          .kerning(QueuePieceMetrics.kerning)
          .lineLimit(1)
          .frame(height: QueuePieceMetrics.lineHeight)
      }
    }
  }
}

private struct QueuePieceIcon: View {
  let kind: QueueItemContent.Kind

  var body: some View {
    switch kind {
    case .link: icon("link")
    case .file: icon("doc")
    case .text, .image: EmptyView()
    }
  }

  private func icon(_ name: String) -> some View {
    Image(systemName: name)
      .font(.system(size: 10.5, weight: .medium))
      .frame(width: QueuePieceMetrics.iconWidth)
  }
}

// The first item again, where the queue starts over.
struct QueueGhostView: View {
  let item: QueueClipboard.QueueItem
  let size: CGSize
  let palette: QueuePalette

  private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 9) }

  var body: some View {
    HStack(spacing: QueuePieceMetrics.iconSpacing) {
      QueueGlyph(kind: .repeats, size: QueuePieceMetrics.iconWidth, lineWidth: 1.7)
      if item.content.kind == .image {
        QueueThumbnail(item: item.item)
          .frame(width: QueuePieceMetrics.imageSize.width, height: size.height)
          .clipShape(shape)
          .opacity(0.45)
      } else {
        QueuePieceText(text: item.content.firstLine)
      }
    }
    .foregroundStyle(palette.secondary)
    .padding(.leading, item.content.kind == .image ? 9 : QueuePieceMetrics.horizontalPadding)
    .padding(.trailing, item.content.kind == .image ? 0 : QueuePieceMetrics.horizontalPadding)
    .frame(width: size.width, height: size.height, alignment: .leading)
    .overlay(shape.strokeBorder(palette.strongFill, lineWidth: 1))
  }
}

struct QueueThumbnail: View {
  // Larger than shown, so filling the frame stays sharp for wide and tall images.
  nonisolated private static let size = NSSize(width: 120, height: 120)

  let item: HistoryItem
  @State private var image: NSImage?

  var body: some View {
    Color.gray.opacity(0.2)
      .overlay {
        if let image {
          Image(nsImage: image)
            .resizable()
            .scaledToFill()
        }
      }
      .task {
        guard image == nil else {
          return
        }
        image = await load()
      }
  }

  @MainActor
  private func load() async -> NSImage? {
    if let url = item.imageSourceURL {
      return await Task.detached(priority: .utility) {
        autoreleasepool { NSImage.downsampled(contentsOf: url, to: Self.size) }
      }.value
    }
    guard let data = item.imageData else {
      return nil
    }
    return await Task.detached(priority: .utility) {
      autoreleasepool { NSImage.downsampled(data: data, to: Self.size) }
    }.value
  }
}

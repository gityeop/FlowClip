import Foundation

// The part of a queue item the window shows, read once when the item is added.
struct QueueItemContent: Hashable {
  enum Kind {
    case text
    case link
    case file
    case image
  }

  static let maximumLines = 4
  private static let maximumLineLength = 200

  let kind: Kind
  let text: String
  let lineCount: Int
  let widestLine: CGFloat
  let firstLineWidth: CGFloat
  // False for images without text, which "paste all" leaves out.
  let hasText: Bool

  init(_ item: HistoryItem) {
    let pasteText = Self.pasteText(of: item)
    hasText = pasteText != nil

    if item.hasImageData {
      kind = .image
      text = ""
    } else if !item.fileURLs.isEmpty {
      kind = .file
      text = item.fileURLs.map(\.lastPathComponent).joined(separator: ", ")
    } else {
      let source = (pasteText ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
      kind = Self.isLink(source) ? .link : .text
      text = Self.shortened(source)
    }

    // Text and font stay fixed when the pointer, separator or window width changes.
    let widths = text.components(separatedBy: "\n").map(QueuePieceMetrics.textWidth)
    lineCount = widths.count
    widestLine = widths.max() ?? 0
    firstLineWidth = widths.first ?? 0
  }

  // The text "paste all" pastes for an item, or nil if it has none.
  static func pasteText(of item: HistoryItem) -> String? {
    var text = item.previewableText
    if item.hasImageData {
      // An image copied from a web page carries markup that reads as an attachment placeholder.
      text = text.replacingOccurrences(of: "\u{FFFC}", with: "")
      if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
        return nil
      }
    }
    return text.isEmpty ? nil : text
  }

  private static func isLink(_ text: String) -> Bool {
    guard text.rangeOfCharacter(from: .whitespacesAndNewlines) == nil,
          let url = URL(string: text) else {
      return false
    }
    return ["http", "https"].contains(url.scheme?.lowercased()) && url.host() != nil
  }

  private static func shortened(_ text: String) -> String {
    let head = text.prefix(maximumLineLength * maximumLines)
    var lines = head
      .split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
      .map { $0.replacingOccurrences(of: "\t", with: " ").prefix(maximumLineLength) }
    if lines.count > maximumLines {
      lines = Array(lines.prefix(maximumLines))
      lines[maximumLines - 1] += " …"
    }
    return lines.joined(separator: "\n")
  }
}

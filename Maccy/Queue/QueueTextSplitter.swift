import AppKit

enum QueueTextSplitter {
  static func split(item: HistoryItem) -> [String] {
    guard let text = extractedText(from: item) else {
      return []
    }

    return split(text: text)
  }

  static func split(text: String) -> [String] {
    let normalized = normalize(text)
    guard normalized.contains("\n") else {
      return [normalized]
    }

    let lines = normalized
      .components(separatedBy: .newlines)
      .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
      .filter { !$0.isEmpty }

    return lines.count > 1 ? lines : [normalized]
  }

  private static func extractedText(from item: HistoryItem) -> String? {
    if let text = item.text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty {
      return text
    }

    if !item.fileURLs.isEmpty || item.hasImageData {
      return nil
    }

    if let text = item.rtf?.string.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty {
      return text
    }

    if let text = item.html?.string.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty {
      return text
    }

    return nil
  }

  private static func normalize(_ text: String) -> String {
    return text
      .replacingOccurrences(of: "\r\n", with: "\n")
      .replacingOccurrences(of: "\r", with: "\n")
      .trimmingCharacters(in: .whitespacesAndNewlines)
  }

}

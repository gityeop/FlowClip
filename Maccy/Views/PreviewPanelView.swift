import AppKit
import SwiftHEXColors
import SwiftUI

// Always-visible preview of the selected item, shown beside the list in a wide popup
// or under it in a narrow one. Replaces waiting for the hover popover.
struct PreviewPanelView: View {
  @Environment(AppState.self) private var appState

  var body: some View {
    Group {
      if let item = appState.history.selectedItem {
        PreviewPanelContent(item: item)
          .id(item.id)
      } else {
        VStack(spacing: 6) {
          Image(systemName: "text.viewfinder")
            .font(.title2)
          Text(verbatim: FlowClipStrings.noSelection)
            .font(.caption)
            .multilineTextAlignment(.center)
        }
        .foregroundStyle(.tertiary)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
  }
}

private struct PreviewPanelContent: View {
  let item: HistoryItemDecorator

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      content
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

      Divider()

      metadata
    }
    .padding(.horizontal, 10)
    .padding(.vertical, 8)
    .task {
      guard item.item.hasImageData else { return }
      // Wait a moment so arrowing quickly through images doesn't decode every one.
      try? await Task.sleep(for: .milliseconds(120))
      guard !Task.isCancelled else { return }
      item.ensurePreviewImage()
    }
  }

  @ViewBuilder
  private var content: some View {
    if item.item.hasImageData {
      if let image = item.previewImage ?? item.thumbnailImage {
        Image(nsImage: image)
          .resizable()
          .scaledToFit()
          .clipShape(.rect(cornerRadius: 6))
          .frame(maxWidth: .infinity, maxHeight: .infinity)
      } else {
        ProgressView()
          .controlSize(.small)
          .frame(maxWidth: .infinity, maxHeight: .infinity)
      }
    } else if !item.item.fileURLs.isEmpty {
      ScrollView {
        VStack(alignment: .leading, spacing: 8) {
          ForEach(item.item.fileURLs, id: \.self) { url in
            HStack(spacing: 8) {
              Image(nsImage: NSWorkspace.shared.icon(forFile: url.path))
                .resizable()
                .frame(width: 24, height: 24)
              VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: url.lastPathComponent)
                  .lineLimit(1)
                  .truncationMode(.middle)
                Text(verbatim: url.deletingLastPathComponent().path)
                  .font(.caption)
                  .foregroundStyle(.secondary)
                  .lineLimit(1)
                  .truncationMode(.middle)
              }
            }
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
      }
    } else if item.kind == .color, let color = NSColor(hexString: item.title) {
      VStack(alignment: .leading, spacing: 8) {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
          .fill(Color(nsColor: color))
          .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
              .strokeBorder(Color.primary.opacity(0.15))
          }
          .frame(maxHeight: 80)
        Text(verbatim: item.title)
          .font(.system(.body, design: .monospaced))
      }
    } else {
      ScrollView {
        Text(verbatim: item.text)
          .font(.system(size: 12, design: item.kind == .link ? .monospaced : .default))
          .frame(maxWidth: .infinity, alignment: .leading)
      }
    }
  }

  private var metadata: some View {
    Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 3) {
      if let application = item.application {
        GridRow {
          label(FlowClipStrings.application)
          HStack(spacing: 4) {
            Image(nsImage: item.applicationImage.nsImage)
              .resizable()
              .frame(width: 12, height: 12)
            Text(verbatim: application)
              .lineLimit(1)
          }
        }
      }

      GridRow {
        label(FlowClipStrings.lastCopied)
        Text(verbatim: "\(RelativeTime.string(for: item.item.lastCopiedAt)) · "
          + item.item.lastCopiedAt.formatted(date: .abbreviated, time: .shortened))
          .lineLimit(1)
      }

      if item.item.numberOfCopies > 1 {
        GridRow {
          label(FlowClipStrings.numberOfCopies)
          Text(verbatim: String(item.item.numberOfCopies))
        }
      }

      if item.item.fileURLs.count > 1 {
        GridRow {
          label(FlowClipStrings.files)
          Text(verbatim: String(item.item.fileURLs.count))
        }
      } else if item.kind == .text || item.kind == .link {
        GridRow {
          label(FlowClipStrings.characters)
          Text(verbatim: item.characterCount.formatted())
        }
      }

      GridRow {
        label(FlowClipStrings.actions)
        Text(verbatim: hints)
          .lineLimit(1)
      }
      .foregroundStyle(.secondary)
    }
    .font(.caption)
  }

  private var hints: String {
    let enter = ItemAction.available(for: item).first { $0.shortcut == "↵" }
    var parts: [String] = []
    if let enter {
      parts.append("↵ \(enter.title(for: item))")
    }
    parts.append("⌘K \(FlowClipStrings.actions)")
    parts.append("\(ItemAction.addToQueueShortcut) \(FlowClipStrings.queue)")
    return parts.joined(separator: "  ·  ")
  }

  private func label(_ text: String) -> some View {
    Text(verbatim: text)
      .foregroundStyle(.secondary)
      .gridColumnAlignment(.leading)
  }
}

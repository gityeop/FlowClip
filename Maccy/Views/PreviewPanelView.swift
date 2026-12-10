import AppKit
import Defaults
import SwiftHEXColors
import SwiftUI

// Always-visible preview of the selected item, shown beside the list.
// Replaces waiting for the hover popover.
struct PreviewPanelView: View {
  @Environment(AppState.self) private var appState

  var body: some View {
    Group {
      if let item = appState.history.selectedItem {
        PreviewPanelContent(item: item)
          .id(item.id)
      } else {
        Image(systemName: "text.viewfinder")
          .font(.title2)
          .foregroundStyle(.tertiary)
          .frame(maxWidth: .infinity, maxHeight: .infinity)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
  }
}

private struct PreviewPanelContent: View {
  let item: HistoryItemDecorator

  @Environment(AppState.self) private var appState

  @Default(.showItemDetails) private var showItemDetails
  @State private var characterCount = 0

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
      characterCount = item.item.previewableText.count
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

  // Facts the list row doesn't show, as icons instead of labels.
  private var metadata: some View {
    HStack(spacing: 10) {
      if !showItemDetails, let application = item.application {
        HStack(spacing: 4) {
          Image(nsImage: item.applicationImage.nsImage)
            .resizable()
            .frame(width: 12, height: 12)
          Text(verbatim: application)
            .lineLimit(1)
        }
      }

      Label {
        Text(verbatim: item.item.lastCopiedAt.formatted(date: .abbreviated, time: .shortened))
      } icon: {
        Image(systemName: "clock")
      }
      .help(FlowClipStrings.lastCopied)

      if item.item.numberOfCopies > 1 {
        Label {
          Text(verbatim: String(item.item.numberOfCopies))
        } icon: {
          Image(systemName: "arrow.triangle.2.circlepath")
        }
        .help(FlowClipStrings.numberOfCopies)
      }

      if item.item.fileURLs.count > 1 {
        Label {
          Text(verbatim: String(item.item.fileURLs.count))
        } icon: {
          Image(systemName: "doc.on.doc")
        }
        .help(FlowClipStrings.files)
      } else if item.kind == .text || item.kind == .link {
        Label {
          Text(verbatim: characterCount.formatted())
        } icon: {
          Image(systemName: "textformat.abc")
        }
        .help(FlowClipStrings.characters)
      }

      Spacer(minLength: 8)

      if let enterAction {
        // Falls back to the action's icon when the facts leave no room for its name.
        ViewThatFits(in: .horizontal) {
          Text(verbatim: "↵ \(enterAction.shortTitle(for: item))")
          HStack(spacing: 3) {
            Text(verbatim: "↵")
            Image(systemName: enterAction.systemImage(for: item))
          }
        }
        .lineLimit(1)
        .help(enterAction.title(for: item))
      }

      Button {
        appState.openActionPanel(for: item)
      } label: {
        HStack(spacing: 3) {
          Text(verbatim: "⌘K")
          Image(systemName: "ellipsis.circle")
        }
        .fixedSize()
      }
      .buttonStyle(.plain)
      .help(FlowClipStrings.actions)
    }
    .labelStyle(CompactLabelStyle())
    .font(.caption)
    .foregroundStyle(.secondary)
  }

  private var enterAction: ItemAction? {
    ItemAction.available(for: item).first { $0.shortcut == "↵" }
  }
}

private struct CompactLabelStyle: LabelStyle {
  func makeBody(configuration: Configuration) -> some View {
    HStack(spacing: 3) {
      configuration.icon
      configuration.title
    }
    .lineLimit(1)
    .fixedSize()
  }
}

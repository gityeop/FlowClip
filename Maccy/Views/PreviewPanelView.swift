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

  // Facts the list row doesn't show, as fixed-size icons so nothing truncates.
  // Names live in tooltips and accessibility labels, not on screen.
  private var metadata: some View {
    HStack(spacing: 10) {
      if !showItemDetails, let application = item.application {
        Image(nsImage: item.applicationImage.nsImage)
          .resizable()
          .frame(width: 12, height: 12)
          .help(application)
          .accessibilityLabel(application)
      }

      Label {
        Text(verbatim: lastCopiedText)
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
      }

      Spacer(minLength: 8)

      if let enterAction {
        HStack(spacing: 3) {
          Image(systemName: "return")
          Image(systemName: enterAction.systemImage(for: item))
        }
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isImage)
        .accessibilityLabel(enterAction.title(for: item))
        .help(enterAction.title(for: item))
      }

      Button {
        appState.openActionPanel(for: item)
      } label: {
        Text(verbatim: "⌘K")
          .fixedSize()
      }
      .buttonStyle(.plain)
      .help(FlowClipStrings.actions)
      .accessibilityLabel(FlowClipStrings.actions)
    }
    .labelStyle(CompactLabelStyle())
    .font(.caption)
    .foregroundStyle(.secondary)
  }

  // The year only matters for items copied before this one.
  private var lastCopiedText: String {
    let date = item.item.lastCopiedAt
    let sameYear = Calendar.current.isDate(date, equalTo: .now, toGranularity: .year)
    let style: Date.FormatStyle = sameYear
      ? .dateTime.month(.abbreviated).day().hour().minute()
      : .dateTime.year().month(.abbreviated).day().hour().minute()
    return date.formatted(style)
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

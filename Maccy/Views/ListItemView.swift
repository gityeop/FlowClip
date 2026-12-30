import Defaults
import SwiftUI

struct ListItemView<Title: View>: View {
  var id: UUID
  var appIcon: ApplicationImage?
  var image: NSImage?
  var accessoryImage: NSImage?
  var attributedTitle: AttributedString?
  var shortcuts: [KeyShortcut]
  var isSelected: Bool
  var help: LocalizedStringKey?
  var details: ListItemDetails?
  @ViewBuilder var title: () -> Title

  @Default(.showApplicationIcons) private var showIcons
  @Environment(AppState.self) private var appState
  @Environment(ModifierFlags.self) private var modifierFlags

  var body: some View {
    HStack(spacing: 0) {
      if showIcons, let appIcon {
        VStack {
          Spacer(minLength: 0)
          Image(nsImage: appIcon.nsImage)
            .resizable()
            .frame(width: 15, height: 15)
          Spacer(minLength: 0)
        }
        .padding(.leading, 4)
        .padding(.vertical, 5)
      }

      Spacer()
        .frame(width: showIcons ? 5 : 10)

      if let accessoryImage {
        Image(nsImage: accessoryImage)
          .accessibilityIdentifier("copy-history-item")
          .padding(.trailing, 5)
          .padding(.vertical, 5)
      }

      VStack(alignment: .leading, spacing: 2) {
        if let image {
          Image(nsImage: image)
            .accessibilityIdentifier("copy-history-item")
            .padding(.vertical, details == nil ? 5 : 1)
        } else {
          ListItemTitleView(attributedTitle: attributedTitle, lineLimit: details == nil ? 1 : 2, title: title)
        }

        if let details {
          ListItemMetaLine(
            details: details,
            isSelected: isSelected,
            showsAppIcon: !(showIcons && appIcon != nil)
          )
        }
      }
      .padding(.trailing, 5)
      .padding(.vertical, details == nil ? 0 : 4)

      Spacer()

      if let queuePosition = details?.queuePosition {
        HStack(spacing: 2) {
          Image(systemName: "tray.full.fill")
          Text(verbatim: String(queuePosition))
            .monospacedDigit()
        }
        .font(.caption2.weight(.semibold))
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .foregroundStyle(isSelected ? Color.white : Color.accentColor)
        .background(Capsule().fill(isSelected ? Color.white.opacity(0.25) : Color.accentColor.opacity(0.15)))
        .help(FlowClipStrings.queuePositionHelp)
        .padding(.trailing, 6)
      }

      if !shortcuts.isEmpty {
        ZStack {
          ForEach(shortcuts) { shortcut in
            KeyboardShortcutView(shortcut: shortcut)
              .opacity(shortcut.isVisible(shortcuts, modifierFlags.flags) ? 1 : 0)
          }
        }
        .padding(.trailing, 10)
      } else {
        Spacer()
          .frame(width: 50)
      }
    }
    .frame(minHeight: Popup.itemHeight)
    .id(id)
    .frame(maxWidth: .infinity, alignment: .leading)
    .foregroundStyle(isSelected ? Color.white : .primary)
    // macOS 26 broke hovering if no background is present.
    // The slight opcaity white background is a workaround
    .background(isSelected ? Color.accentColor.opacity(0.8) : .white.opacity(0.001))
    .clipShape(.rect(cornerRadius: Popup.cornerRadius))
    .onHover { hovering in
      if hovering {
        if !appState.isKeyboardNavigating {
          appState.selectWithoutScrolling(id)
        } else {
          appState.hoverSelectionWhileKeyboardNavigating = id
        }
      }
    }
    .help(help ?? "")
  }
}

struct ListItemDetails {
  var kind: HistoryItemDecorator.ContentKind
  var application: String?
  var appIcon: ApplicationImage?
  var date: Date
  var isPinned: Bool
  var queuePosition: Int?

  init(item: HistoryItemDecorator) {
    kind = item.kind
    application = item.application
    appIcon = item.item.application == nil ? nil : item.applicationImage
    date = item.item.lastCopiedAt
    isPinned = item.isPinned
    queuePosition = QueueClipboard.shared.pendingPosition(of: item.item)
  }
}

// Second line of a history row: type, pin state, source app and how long ago it was copied.
struct ListItemMetaLine: View {
  @Environment(HistoryClock.self) private var clock
  let details: ListItemDetails
  let isSelected: Bool
  let showsAppIcon: Bool

  var body: some View {
    HStack(spacing: 4) {
      Image(systemName: details.kind.systemImage)
        .help(details.kind.label)
      if details.isPinned {
        Image(systemName: "pin.fill")
      }
      if showsAppIcon, let appIcon = details.appIcon {
        Image(nsImage: appIcon.nsImage)
          .resizable()
          .frame(width: 11, height: 11)
      }
      if let application = details.application {
        Text(verbatim: application)
          .lineLimit(1)
        Text(verbatim: "·")
      }
      Text(verbatim: RelativeTime.string(for: details.date, relativeTo: clock.now))
        .lineLimit(1)
    }
    .font(.caption)
    .imageScale(.small)
    .foregroundStyle(isSelected ? Color.white.opacity(0.85) : Color.secondary)
  }
}

enum RelativeTime {
  private static let formatter: RelativeDateTimeFormatter = {
    let formatter = RelativeDateTimeFormatter()
    formatter.unitsStyle = .short
    formatter.dateTimeStyle = .named
    return formatter
  }()

  static func string(for date: Date, relativeTo now: Date) -> String {
    if now.timeIntervalSince(date) < 60 {
      return FlowClipStrings.justNow
    }

    return formatter.localizedString(for: date, relativeTo: now)
  }
}

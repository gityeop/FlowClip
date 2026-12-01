import SwiftUI

// A small command menu over the popup, opened with ⌘K or → on the selected item.
struct ActionPanelView: View {
  let item: HistoryItemDecorator

  @Environment(AppState.self) private var appState

  var body: some View {
    let actions = ItemAction.available(for: item)

    ZStack {
      Color.black.opacity(0.12)
        .contentShape(Rectangle())
        .onTapGesture {
          appState.closeActionPanel()
        }

      VStack(alignment: .leading, spacing: 0) {
        HStack(spacing: 6) {
          Image(systemName: item.kind.systemImage)
          Text(verbatim: item.title.isEmpty ? item.kind.label : item.title)
            .lineLimit(1)
            .truncationMode(.middle)
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 12)
        .padding(.top, 9)
        .padding(.bottom, 6)

        Divider()
          .padding(.horizontal, 6)
          .padding(.bottom, 4)

        ForEach(Array(actions.enumerated()), id: \.element) { index, action in
          if action == .delete {
            Divider()
              .padding(.horizontal, 6)
              .padding(.vertical, 3)
          }

          ActionPanelRow(
            action: action,
            item: item,
            isSelected: appState.actionPanelSelection == index
          )
          .onHover { hovering in
            if hovering {
              appState.actionPanelSelection = index
            }
          }
          .onTapGesture {
            action.perform(on: item)
          }
        }
      }
      .padding(.bottom, 5)
      .frame(width: 270)
      .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
      .overlay {
        RoundedRectangle(cornerRadius: 10, style: .continuous)
          .strokeBorder(Color.primary.opacity(0.12))
      }
      .shadow(color: .black.opacity(0.25), radius: 14, y: 6)
      .padding(16)
    }
    .transition(.opacity)
  }
}

private struct ActionPanelRow: View {
  let action: ItemAction
  let item: HistoryItemDecorator
  let isSelected: Bool

  var body: some View {
    HStack(spacing: 8) {
      Image(systemName: action.systemImage(for: item))
        .frame(width: 16)
      Text(verbatim: action.title(for: item))
      Spacer(minLength: 8)
      if let shortcut = action.shortcut {
        Text(verbatim: shortcut)
          .font(.caption)
          .foregroundStyle(isSelected ? Color.white.opacity(0.85) : Color.secondary)
      }
    }
    .padding(.horizontal, 8)
    .frame(height: Popup.itemHeight + 2)
    .foregroundStyle(isSelected ? Color.white : (action.isDestructive ? Color.red : Color.primary))
    .background(
      isSelected ? Color.accentColor.opacity(0.8) : Color.white.opacity(0.001),
      in: RoundedRectangle(cornerRadius: Popup.cornerRadius, style: .continuous)
    )
    .padding(.horizontal, 5)
    .contentShape(Rectangle())
  }
}

import Defaults
import SwiftUI

struct HistoryItemView: View {
  @Bindable var item: HistoryItemDecorator

  @Environment(AppState.self) private var appState
  @Default(.showItemDetails) private var showItemDetails

  var body: some View {
    ListItemView(
      id: item.id,
      appIcon: item.applicationImage,
      image: item.thumbnailImage,
      accessoryImage: item.thumbnailImage != nil ? nil : ColorImage.from(item.title),
      attributedTitle: item.attributedTitle,
      shortcuts: item.shortcuts,
      isSelected: item.isSelected,
      details: showItemDetails ? ListItemDetails(item: item) : nil
    ) {
      Text(verbatim: item.title.isEmpty ? item.kind.label : item.title)
    }
    .contextMenu {
      ForEach(ItemAction.available(for: item)) { action in
        if action == .delete {
          Divider()
        }
        Button(role: action.isDestructive ? .destructive : nil) {
          action.perform(on: item)
        } label: {
          Label(action.title(for: item), systemImage: action.systemImage(for: item))
        }
      }
    }
    .onAppear {
      item.ensureThumbnailImage()
    }
    .onTapGesture {
      appState.history.select(item)
    }
    .popover(isPresented: $item.showPreview, arrowEdge: .trailing) {
      PreviewItemView(item: item)
        .onAppear {
          item.ensurePreviewImage()
        }
        .onDisappear {
          if !item.isSelected {
            item.cleanupPreviewImage()
          }
        }
    }
  }
}

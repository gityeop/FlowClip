import Defaults
import SwiftUI
import UniformTypeIdentifiers

private struct QueueControlDividerMidpointsPreferenceKey: PreferenceKey {
  static var defaultValue: [CGFloat] = []

  static func reduce(value: inout [CGFloat], nextValue: () -> [CGFloat]) {
    value.append(contentsOf: nextValue())
  }
}

struct QueueContentView: View {
  @State var queue = QueueClipboard.shared
  @Default(.queueCyclePaste) var queueCyclePaste
  @Default(.queuePasteLifo) var queuePasteLifo
  @Default(.queueAutoSplitText) var queueAutoSplitText
  @Default(.queueSeparator) var queueSeparator
  @Default(.queueSeparatorPresets) var queueSeparatorPresets
  @Default(.queueActiveSeparatorPresetIndex) var queueActiveSeparatorPresetIndex
  @State private var isHoveringClose = false
  @State private var draggingQueueItemID: UUID?

  private func toggleCyclePaste() {
    queueCyclePaste.toggle()
    NSSound.playMorseFeedback()
  }

  private func togglePasteOrder() {
    queuePasteLifo.toggle()
    NSSound.playMorseFeedback()
  }

  private func toggleAutoSplitText() {
    queueAutoSplitText.toggle()
    NSSound.playMorseFeedback()
  }

  private func cycleSeparatorPreset() {
    queueActiveSeparatorPresetIndex = QueueSeparator.cycleCurrentPreset()
    NSSound.playMorseFeedback()
  }

  private var separatorPresetPreview: String {
    QueueSeparator.currentPresetPreview()
  }

  var body: some View {
    ZStack {
      VStack(alignment: .leading, spacing: 0) {
        // Header
        ZStack {
          QueueWindowDragHandleView()
            .frame(maxWidth: .infinity)
            .frame(height: 22)

          Text("Queue Clipboard")
            .font(.system(size: 13, weight: .semibold))
            .frame(maxWidth: .infinity, alignment: .center)
            .allowsHitTesting(false)
            
          HStack {
            Button(action: { AppState.shared.appDelegate?.queuePanel.close() }) {
              Image(systemName: isHoveringClose ? "xmark.circle.fill" : "circle.fill")
                .font(.system(size: 14))
                .foregroundColor(.red)
            }
            .buttonStyle(.plain)
            .onHover { inside in
              isHoveringClose = inside
              if inside {
                NSCursor.pointingHand.push()
              } else {
                NSCursor.pop()
              }
            }
            
            Spacer()
          }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color(NSColor.windowBackgroundColor).opacity(0.5))

        // List
        if queue.items.isEmpty {
          Spacer()
          Text("Empty Queue")
            .foregroundColor(.secondary)
            .font(.system(size: 12))
            .frame(maxWidth: .infinity, alignment: .center)
          Spacer()
        } else {
          ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
              ForEach(queue.items) { queueItem in
                QueueItemView(queueItem: queueItem)
                  .onDrag {
                    draggingQueueItemID = queueItem.id
                    return NSItemProvider(object: queueItem.id.uuidString as NSString)
                  }
                  .onDrop(
                    of: [UTType.text],
                    delegate: QueueItemReorderDropDelegate(
                      targetItemID: queueItem.id,
                      queue: queue,
                      draggingQueueItemID: $draggingQueueItemID
                    )
                  )
              }

              Color.clear
                .frame(height: 16)
                .onDrop(
                  of: [UTType.text],
                  delegate: QueueReorderToEndDropDelegate(
                    queue: queue,
                    draggingQueueItemID: $draggingQueueItemID
                  )
                )
            }
            .padding(.bottom, 60)
          }
          .scrollIndicators(.hidden)
        }
      }
      
      // Floating Controls (Bottom)
      VStack {
        Spacer()
        HStack {
          // Left Group: Cycle + LIFO/FIFO
          HStack(spacing: 12) {
            Button(action: toggleCyclePaste) {
              Image(systemName: "arrow.triangle.2.circlepath")
                .font(.system(size: 14))
                .foregroundColor(queueCyclePaste ? .accentColor : .primary)
            }
            .buttonStyle(.plain)
            .help("Cycle Paste")

            Divider()
              .frame(height: 12)
              .background {
                GeometryReader { proxy in
                  Color.clear.preference(
                    key: QueueControlDividerMidpointsPreferenceKey.self,
                    value: [proxy.frame(in: .named("queue-control-space")).midX]
                  )
                }
              }

            Button(action: toggleAutoSplitText) {
              Image(systemName: "list.bullet.indent")
                .font(.system(size: 14))
                .foregroundColor(queueAutoSplitText ? .accentColor : .primary)
            }
            .buttonStyle(.plain)
            .help("Auto-Split Queue Items")

            Divider()
              .frame(height: 12)
              .background {
                GeometryReader { proxy in
                  Color.clear.preference(
                    key: QueueControlDividerMidpointsPreferenceKey.self,
                    value: [proxy.frame(in: .named("queue-control-space")).midX]
                  )
                }
              }

            Button(action: togglePasteOrder) {
              Text(queuePasteLifo ? "LIFO" : "FIFO")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.accentColor)
            }
            .buttonStyle(.plain)
            .frame(width: 30) // Fixed width to prevent jitter
            .help("Toggle Paste Order")

            Divider()
              .frame(height: 12)
              .background {
                GeometryReader { proxy in
                  Color.clear.preference(
                    key: QueueControlDividerMidpointsPreferenceKey.self,
                    value: [proxy.frame(in: .named("queue-control-space")).midX]
                  )
                }
              }

            Button(action: cycleSeparatorPreset) {
              Text(separatorPresetPreview)
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .foregroundColor(.accentColor)
            }
            .buttonStyle(.plain)
            .frame(width: 42)
            .help("Cycle Separator Preset")
          }
          .padding(.horizontal, 12)
          .padding(.vertical, 8)
          .coordinateSpace(name: "queue-control-space")
          .background(.regularMaterial, in: Capsule())
          .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
          .overlayPreferenceValue(QueueControlDividerMidpointsPreferenceKey.self) { points in
            GeometryReader { proxy in
              let sortedPoints = points.sorted()
              let firstDividerX = sortedPoints.first ?? proxy.size.width / 4
              let secondDividerX = sortedPoints.count > 1 ? sortedPoints[1] : proxy.size.width / 2
              let thirdDividerX = sortedPoints.count > 2 ? sortedPoints[2] : proxy.size.width * 3 / 4

              HStack(spacing: 0) {
                Color.clear
                  .frame(width: max(0, firstDividerX))
                  .contentShape(Rectangle())
                  .onTapGesture(perform: toggleCyclePaste)

                Color.clear
                  .frame(width: max(0, secondDividerX - firstDividerX))
                  .contentShape(Rectangle())
                  .onTapGesture(perform: toggleAutoSplitText)

                Color.clear
                  .frame(width: max(0, thirdDividerX - secondDividerX))
                  .contentShape(Rectangle())
                  .onTapGesture(perform: togglePasteOrder)

                Color.clear
                  .frame(maxWidth: .infinity)
                  .contentShape(Rectangle())
                  .onTapGesture(perform: cycleSeparatorPreset)
              }
            }
          }
          .overlay(
            Capsule()
              .stroke(Color.primary.opacity(0.1), lineWidth: 0.5)
          )
          
          Spacer()
          
          // Right Button: Clear
          Button(action: {
            queue.clear()
            NSSound.playMorseFeedback()
          }) {
            Image(systemName: "trash")
              .font(.system(size: 14))
              .foregroundColor(.red.opacity(0.8))
          }
          .buttonStyle(.plain)
          .padding(8)
          .background(.regularMaterial, in: Circle())
          .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
          .overlay(
            Circle()
              .stroke(Color.primary.opacity(0.1), lineWidth: 0.5)
          )
          .help("Clear Queue")
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
      }
    }
    .frame(minWidth: 260, minHeight: 360)
    .background(
      ZStack {
        VisualEffectView()
      }
      .ignoresSafeArea()
    )
    .clipShape(RoundedRectangle(cornerRadius: 12))
  }
}

private struct QueueWindowDragHandleView: NSViewRepresentable {
  func makeNSView(context: Context) -> QueueWindowDragHandleNSView {
    QueueWindowDragHandleNSView()
  }

  func updateNSView(_ nsView: QueueWindowDragHandleNSView, context: Context) {}
}

private final class QueueWindowDragHandleNSView: NSView {
  override func mouseDown(with event: NSEvent) {
    window?.performDrag(with: event)
  }
}

private struct QueueItemReorderDropDelegate: DropDelegate {
  let targetItemID: UUID
  let queue: QueueClipboard
  @Binding var draggingQueueItemID: UUID?

  func validateDrop(info: DropInfo) -> Bool {
    draggingQueueItemID != nil
  }

  func dropEntered(info: DropInfo) {
    guard let draggingQueueItemID else {
      return
    }

    queue.move(itemWithID: draggingQueueItemID, beforeItemWithID: targetItemID)
  }

  func dropUpdated(info: DropInfo) -> DropProposal? {
    DropProposal(operation: .move)
  }

  func performDrop(info: DropInfo) -> Bool {
    draggingQueueItemID = nil
    return true
  }
}

private struct QueueReorderToEndDropDelegate: DropDelegate {
  let queue: QueueClipboard
  @Binding var draggingQueueItemID: UUID?

  func validateDrop(info: DropInfo) -> Bool {
    draggingQueueItemID != nil
  }

  func dropEntered(info: DropInfo) {
    guard let draggingQueueItemID else {
      return
    }

    queue.moveToEnd(itemWithID: draggingQueueItemID)
  }

  func dropUpdated(info: DropInfo) -> DropProposal? {
    DropProposal(operation: .move)
  }

  func performDrop(info: DropInfo) -> Bool {
    draggingQueueItemID = nil
    return true
  }
}

struct QueueItemView: View {
  let queueItem: QueueClipboard.QueueItem
  @State private var isHovering = false
  @State private var thumbnailImage: NSImage?

  private static let thumbnailSize = NSSize(width: 80, height: 45)

  var body: some View {
    ZStack(alignment: .trailing) {
      HStack(alignment: .top, spacing: 10) {
        VStack(alignment: .leading, spacing: 2) {
          if let image = thumbnailImage {
            Image(nsImage: image)
              .resizable()
              .aspectRatio(contentMode: .fit)
              .frame(width: Self.thumbnailSize.width, height: Self.thumbnailSize.height)
              .cornerRadius(4)
          } else if queueItem.item.hasImageData {
            ProgressView()
              .frame(width: Self.thumbnailSize.width, height: Self.thumbnailSize.height)
          }
          Text(queueItem.item.title)
            .font(.system(size: 12, weight: .medium))
            .lineLimit(2)
            .multilineTextAlignment(.leading)
        }
        Spacer()
      }
      .padding(.horizontal, 10)
      .padding(.vertical, 8)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(isHovering ? Color.primary.opacity(0.08) : Color.clear)
      .contentShape(Rectangle())
      .onTapGesture {
        // 1. Ensure focus goes back to the previous app
        NSApp.deactivate()
        
        // 2. Prepare for internal paste bypass
        QueueClipboardManager.shared.isInternalPaste = true
        
        // 3. Copy the item
        Clipboard.shared.copy(queueItem.item, removeFormatting: Defaults[.removeFormattingByDefault])
        
        // 4. Paste with a slight delay to allow focus switch
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
          Clipboard.shared.paste()
        }
      }
      
      if isHovering {
        Button(action: {
          QueueClipboard.shared.remove(id: queueItem.id)
        }) {
          Image(systemName: "xmark")
            .foregroundColor(.secondary)
            .font(.system(size: 9, weight: .bold))
        }
        .buttonStyle(.plain)
        .transition(.opacity)
        .padding(.trailing, 10)
      }
    }
    .opacity(queueItem.isPasted ? 0.3 : 1.0)
    .onHover { hovering in
      withAnimation(.easeInOut(duration: 0.1)) {
        isHovering = hovering
      }
    }
    .task(id: queueItem.id) {
      await generateThumbnailIfNeeded()
    }
    .onDisappear {
      thumbnailImage?.recache()
      thumbnailImage = nil
    }
  }

  @MainActor
  private func generateThumbnailIfNeeded() async {
    guard thumbnailImage == nil, queueItem.item.hasImageData else {
      return
    }

    let item = queueItem.item
    let thumbnailImage: NSImage?
    if let imageSourceURL = item.imageSourceURL {
      thumbnailImage = await Task.detached(priority: .utility) {
        autoreleasepool {
          NSImage.downsampled(contentsOf: imageSourceURL, to: Self.thumbnailSize)
        }
      }.value
    } else if let imageData = item.imageData {
      thumbnailImage = await Task.detached(priority: .utility) {
        autoreleasepool {
          NSImage.downsampled(data: imageData, to: Self.thumbnailSize)
        }
      }.value
    } else {
      thumbnailImage = nil
    }

    guard !Task.isCancelled else {
      return
    }

    self.thumbnailImage = thumbnailImage
  }
}

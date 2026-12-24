import Defaults
import SwiftUI

// The custom separators. Which separator is in use is chosen in the queue window.
struct QueueSeparatorSettingsView: View {
  @Default(.queueSeparatorPresets) private var presets
  @Default(.queueSeparatorPresetModes) private var presetModes
  @Default(.queueActiveSeparatorPresetIndex) private var activeIndex

  @State private var index = 0
  @State private var showHelp = false

  private var text: Binding<String> {
    Binding {
      QueueSeparator.presetText(at: index, presets: presets, presetModes: presetModes)
    } set: { text in
      QueueSeparator.savePreset(text, at: index)
    }
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack(spacing: 8) {
        Text("QueueSeparatorPreset", tableName: "GeneralSettings")
          .foregroundStyle(.secondary)
        Picker("", selection: $index) {
          ForEach(0..<QueueSeparator.presetCount, id: \.self) { index in
            Text("\(index + 1)")
              .tag(index)
          }
        }
        .labelsHidden()
        .frame(width: 70, alignment: .leading)
      }

      HStack(spacing: 6) {
        TextField("", text: text)
          .textFieldStyle(.roundedBorder)
          .frame(width: 180)
          .padding(.leading, 4)
        Button(action: { showHelp.toggle() }) {
          Image(systemName: "questionmark.circle")
            .font(.body)
            .foregroundColor(.secondary)
        }
        .buttonStyle(.borderless)
        .popover(isPresented: $showHelp) {
          Text(NSLocalizedString("CustomSeparatorTooltip", tableName: "GeneralSettings", comment: ""))
            .padding()
        }
      }

      Button(action: { QueueSeparator.deletePreset(at: index) }) {
        Text("QueueSeparatorDeletePreset", tableName: "GeneralSettings")
      }
      .buttonStyle(.bordered)
      .disabled(text.wrappedValue.isEmpty)
    }
    .frame(width: 360, alignment: .leading)
    .onAppear {
      index = QueueSeparator.normalizedPresetIndex(activeIndex)
    }
    .onChange(of: activeIndex) {
      index = QueueSeparator.normalizedPresetIndex(activeIndex)
    }
    .onChange(of: index) {
      QueueSeparator.offerPreset(at: index)
    }
  }
}

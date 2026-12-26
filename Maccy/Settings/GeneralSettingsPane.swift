import SwiftUI
import Defaults
import KeyboardShortcuts
import LaunchAtLogin
import Settings

@MainActor
struct GeneralSettingsPane: View {
  private let notificationsURL = URL(
    string: "x-apple.systempreferences:com.apple.preference.notifications?id=\(Bundle.main.bundleIdentifier ?? "")"
  )

  @Default(.searchMode) private var searchMode

  @State private var copyModifier = HistoryItemAction.copy.modifierFlags.description
  @State private var pasteModifier = HistoryItemAction.paste.modifierFlags.description
  @State private var pasteWithoutFormatting = HistoryItemAction.pasteWithoutFormatting.modifierFlags.description

  @State private var updater = SoftwareUpdater()
  @State private var accessibility = Accessibility.shared

  var body: some View {
    Settings.Container(contentWidth: 520) {
      Settings.Section(
        bottomDivider: true,
        label: { Text("AccessibilityPermission") }
      ) {
        HStack(spacing: 12) {
          AccessibilityStatusView(accessibility: accessibility)
          Button("OpenSystemSettings", action: accessibility.openSystemSettings)
        }
      }

      Settings.Section(title: "", bottomDivider: true) {
        LaunchAtLogin.Toggle {
          Text("LaunchAtLogin", tableName: "GeneralSettings")
        }
        Toggle(isOn: $updater.automaticallyChecksForUpdates) {
          Text("CheckForUpdates", tableName: "GeneralSettings")
        }
        Button(
          action: { updater.checkForUpdates() },
          label: { Text("CheckNow", tableName: "GeneralSettings") }
        )
      }

      Settings.Section(label: { Text("Open", tableName: "GeneralSettings") }) {
        KeyboardShortcuts.Recorder(for: .popup, onChange: { newShortcut in
          if newShortcut == nil {
            // No shortcut is recorded. Remove keys monitor
            AppState.shared.popup.deinitEventsMonitor()
          } else {
            // User is using shortcut. Ensure keys monitor is initialized
            AppState.shared.popup.initEventsMonitor()
          }
        })
          .help(Text("OpenTooltip", tableName: "GeneralSettings"))
      }

      Settings.Section(label: { Text("Pin", tableName: "GeneralSettings") }) {
        KeyboardShortcuts.Recorder(for: .pin)
          .help(Text("PinTooltip", tableName: "GeneralSettings"))
      }
      Settings.Section(
        label: { Text("Delete", tableName: "GeneralSettings") }
      ) {
        KeyboardShortcuts.Recorder(for: .delete)
          .help(Text("DeleteTooltip", tableName: "GeneralSettings"))
      }

      Settings.Section(
        label: { Text("Open Queue:", tableName: "GeneralSettings") }
      ) {
        KeyboardShortcuts.Recorder(for: .queue)
      }

      Settings.Section(
        label: { Text("Clear Queue:", tableName: "GeneralSettings") }
      ) {
        KeyboardShortcuts.Recorder(for: .queueClear)
      }
      
      Settings.Section(
        label: { Text("Paste All:", tableName: "GeneralSettings") }
      ) {
        KeyboardShortcuts.Recorder(for: .queuePasteAll)
      }

      Settings.Section(
        label: { Text("ToggleQueueAutoSplit", tableName: "GeneralSettings") }
      ) {
        KeyboardShortcuts.Recorder(for: .queueToggleSplit)
      }

      Settings.Section(
        label: { Text("ToggleQueueOrder", tableName: "GeneralSettings") }
      ) {
        KeyboardShortcuts.Recorder(for: .queueTogglePasteOrder)
      }

      Settings.Section(
        bottomDivider: true,
        label: { Text("CycleQueueSeparatorPreset", tableName: "GeneralSettings") }
      ) {
        KeyboardShortcuts.Recorder(for: .queueCycleSeparatorPreset)
      }

      Settings.Section(
        bottomDivider: true,
        label: { Text("Search", tableName: "GeneralSettings") }
      ) {
        Picker("", selection: $searchMode) {
          ForEach(Search.Mode.allCases) { mode in
            Text(mode.description)
          }
        }
        .labelsHidden()
        .frame(width: 180, alignment: .leading)
      }

      Settings.Section(
        bottomDivider: true,
        label: { Text("Behavior", tableName: "GeneralSettings") }
      ) {
        Defaults.Toggle(key: .pasteByDefault) {
          Text("PasteAutomatically", tableName: "GeneralSettings")
        }
        .onChange(refreshModifiers)
        .fixedSize(horizontal: false, vertical: true)

        Defaults.Toggle(key: .removeFormattingByDefault) {
          Text("PasteWithoutFormatting", tableName: "GeneralSettings")
        }
        .onChange(refreshModifiers)
        .fixedSize(horizontal: false, vertical: true)

        Defaults.Toggle(key: .queueAutoSplitText) {
          Text("QueueAutoSplitCopiedText", tableName: "GeneralSettings")
        }
        .fixedSize(horizontal: false, vertical: true)

        Text(String(
          format: NSLocalizedString("Modifiers", tableName: "GeneralSettings", comment: ""),
          copyModifier, pasteModifier, pasteWithoutFormatting
        ))
        .fixedSize(horizontal: false, vertical: true)
        .foregroundStyle(.gray)
        .controlSize(.small)
      }

      Settings.Section(
        bottomDivider: true,
        label: { Text("QueuePasteSeparator", tableName: "GeneralSettings") }
      ) {
        QueueSeparatorSettingsView()
      }


      Settings.Section(title: "") {
        if let notificationsURL = notificationsURL {
          Link(destination: notificationsURL, label: {
            Text("NotificationsAndSounds", tableName: "GeneralSettings")
          })
        }
      }
    }
    .task {
      await accessibility.monitor()
    }
  }

  private func refreshModifiers(_ sender: Sendable) {
    copyModifier = HistoryItemAction.copy.modifierFlags.description
    pasteModifier = HistoryItemAction.paste.modifierFlags.description
    pasteWithoutFormatting = HistoryItemAction.pasteWithoutFormatting.modifierFlags.description
  }
}

#Preview {
  GeneralSettingsPane()
    .environment(\.locale, .init(identifier: "en"))
}

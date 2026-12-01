import Foundation

// Strings for FlowClip-specific UI. Each string carries an English default, so locales
// without a translation fall back to English instead of showing the raw key.
enum FlowClipStrings {
  private static func string(_ key: String, _ english: String) -> String {
    NSLocalizedString(key, tableName: "Localizable", bundle: .main, value: english, comment: "")
  }

  static var actionCopy: String { string("fc_action_copy", "Copy") }
  static var actionPaste: String { string("fc_action_paste", "Paste") }
  static var actionPasteWithoutFormatting: String {
    string("fc_action_paste_without_formatting", "Paste Without Formatting")
  }
  static var actionAddToQueue: String { string("fc_action_add_to_queue", "Add to Queue") }
  static var actionRemoveFromQueue: String { string("fc_action_remove_from_queue", "Remove from Queue") }
  static var actionPin: String { string("fc_action_pin", "Pin") }
  static var actionUnpin: String { string("fc_action_unpin", "Unpin") }
  static var actionRevealInFinder: String { string("fc_action_reveal_in_finder", "Show in Finder") }
  static var actionDelete: String { string("fc_action_delete", "Delete") }
  static var actions: String { string("fc_actions", "Actions") }

  static var kindText: String { string("fc_kind_text", "Text") }
  static var kindLink: String { string("fc_kind_link", "Link") }
  static var kindColor: String { string("fc_kind_color", "Color") }
  static var kindFile: String { string("fc_kind_file", "File") }
  static var kindImage: String { string("fc_kind_image", "Image") }

  static var justNow: String { string("fc_just_now", "Just now") }
  static var noSelection: String { string("fc_no_selection", "Select an item to preview it") }
  static var application: String { string("fc_application", "App") }
  static var lastCopied: String { string("fc_last_copied", "Last copied") }
  static var firstCopied: String { string("fc_first_copied", "First copied") }
  static var numberOfCopies: String { string("fc_number_of_copies", "Copies") }
  static var characters: String { string("fc_characters", "Characters") }
  static var files: String { string("fc_files", "Files") }

  static var queue: String { string("fc_queue", "Queue") }
  static var queueChipHelp: String {
    string("fc_queue_chip_help", "Items waiting in the queue. Click to open the queue window.")
  }
  static var queuePositionHelp: String { string("fc_queue_position_help", "Paste order in the queue") }

  static var showPreviewPanel: String { string("fc_show_preview_panel", "Show preview panel") }
  static var showItemDetails: String { string("fc_show_item_details", "Show item details (app, time, type)") }
}

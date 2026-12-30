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

  static var kindText: String { string("fc_kind_text", "Text") }
  static var kindLink: String { string("fc_kind_link", "Link") }
  static var kindColor: String { string("fc_kind_color", "Color") }
  static var kindFile: String { string("fc_kind_file", "File") }
  static var kindImage: String { string("fc_kind_image", "Image") }

  static var justNow: String { string("fc_just_now", "Just now") }

  static var lastCopied: String { string("fc_last_copied", "Last copied") }
  static var numberOfCopies: String { string("fc_number_of_copies", "Copies") }
  static var files: String { string("fc_files", "Files") }
  static var actions: String { string("fc_actions", "Actions") }

  static var queue: String { string("fc_queue", "Queue") }
  static var queueChipHelp: String {
    string("fc_queue_chip_help", "Items waiting in the queue. Click to open the queue window.")
  }
  static var queuePositionHelp: String { string("fc_queue_position_help", "Paste order in the queue") }

  static var queueClose: String { string("fc_queue_close", "Close") }
  static var queueAutoSplit: String {
    String(localized: "QueueAutoSplitCopiedText", table: "GeneralSettings")
  }
  static var queueClear: String { string("fc_queue_clear", "Clear Queue") }
  static var queueUndo: String { string("fc_queue_undo", "Undo") }
  static var queueOrder: String { string("fc_queue_order", "Reverse Order") }
  static var queueNewestFirst: String { string("fc_queue_newest_first", "Newest First") }
  static var queueOldestFirst: String { string("fc_queue_oldest_first", "Oldest First") }
  static var queueRepeat: String { string("fc_queue_repeat", "Repeat") }
  static var queuePasteAll: String { string("fc_queue_paste_all", "Paste All") }
  static var queueRemove: String { string("fc_queue_remove", "Remove") }
  static var queuePasteFromHere: String { string("fc_queue_paste_from_here", "Paste from Here") }
  static var queueMoveEarlier: String { string("fc_queue_move_earlier", "Move Earlier") }
  static var queueMoveLater: String { string("fc_queue_move_later", "Move Later") }
  static var queueNext: String { string("fc_queue_next", "Next") }
  static var queuePasted: String { string("fc_queue_pasted", "Pasted") }
  static var queueEmpty: String { string("fc_queue_empty", "Empty Queue") }
  static var queueSeparator: String { string("fc_queue_separator", "Separator") }
  static var queueSeparatorComma: String { string("fc_queue_separator_comma", "Comma") }
  static var queueSeparatorSpace: String { string("fc_queue_separator_space", "Space") }
  static var queueSeparatorTab: String { string("fc_queue_separator_tab", "Tab") }
  static var queueSeparatorNewline: String { string("fc_queue_separator_newline", "New Line") }
  static var queueSeparatorNone: String { string("fc_queue_separator_none", "None") }

  static var showPreviewPanel: String { string("fc_show_preview_panel", "Show preview panel") }
  static var showItemDetails: String { string("fc_show_item_details", "Show item details (app, time, type)") }
}

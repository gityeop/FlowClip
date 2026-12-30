# FlowClip

[![Release](https://img.shields.io/github/v/release/gityeop/FlowClip)](https://github.com/gityeop/FlowClip/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/gityeop/FlowClip/total)](https://github.com/gityeop/FlowClip/releases)
[![License](https://img.shields.io/github/license/gityeop/FlowClip)](LICENSE)

<img align="left" width="96" height="96" src="docs/icon_readme.png" alt="">

**FlowClip** is a clipboard manager for macOS 14 and later. Copy several items, then paste them one at a time into a form or join them into a single block of text.

[Roadmap](https://github.com/gityeop/FlowClip/issues/6) · [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md)

<br clear="left"/>

## From history to a queue

FlowClip is a fork of [Maccy](https://github.com/p0deje/Maccy). The history stores what you copied. The queue controls what gets pasted next.

| Task | History inherited from Maccy | FlowClip queue |
| --- | --- | --- |
| Reuse a snippet | Search with ⇧⌘C and select an item | Queue several items for repeated pastes |
| Fill a form | Pick a value from history for each field | Choose oldest or newest first, then paste once per field |
| Collect a list | Retrieve individual entries | Join text with a newline, a comma or a custom separator |

[![Watch the FlowClip demo showing how to arrange and paste a queue](docs/queue-preview.jpg)](docs/FlowClip-Queue-EN-v2.mp4)

[Watch the queue demo (32 seconds, MP4)](docs/FlowClip-Queue-EN-v2.mp4)

## Try it with two fields

Grant FlowClip Accessibility access in System Settings → Privacy & Security, then restart the app. Use a blank document for this example.

1. Open the queue with **⌥⇧V**. Start with an empty queue.
2. Copy `Seoul` and then `Busan` separately with **⌘C**.
3. Press **⌘V** twice, moving to a new line between pastes. New installs paste in the order you copied, so you get `Seoul` then `Busan`. The order button in the queue window reverses it. Hover over a button to see the result before you click.

### Paste the whole queue

Start with an empty queue (**⌥⇧Delete** clears it). Copy `Apple` first, then `Pear`, each with **⌘C**. Set **Separator** to **Space** and click **Paste All** in a blank document.

| Paste order | Text in the document |
| --- | --- |
| **Oldest First** | `Apple Pear` |
| **Newest First** | `Pear Apple` |

To try the other order, repeat the same two copies in an empty queue, click **Reverse Order**, then use **Paste All** in a fresh document. Only waiting text is pasted. You can set a custom separator and a **Paste All** shortcut in Settings.

## Recent changes

- [1.0.26](https://github.com/gityeop/FlowClip/releases/tag/v1.0.26) added a preview beside the history list. [1.0.27](https://github.com/gityeop/FlowClip/releases/tag/v1.0.27) compacted its footer.
- [1.0.25](https://github.com/gityeop/FlowClip/releases/tag/v1.0.25) keeps clipboard history visible when many items are pinned.

## Install

### GitHub Releases
Download the latest version from the [Releases page](https://github.com/gityeop/FlowClip/releases/latest).

### Homebrew
```sh
brew tap gityeop/flowclip
brew install --cask flowclip
```

## History shortcuts

Open history with **⇧⌘C**, then type to search. With the default shortcuts, Return copies the selection and Option–Return pastes it. Check Settings if you have changed the default action.

## License

[MIT License](LICENSE).

Based on [Maccy](https://github.com/p0deje/Maccy) by Alex Rodionov.
Copyright (c) 2026 Sang Yeop Lim (FlowClip)
Copyright (c) 2018 Alex Rodionov (Maccy)

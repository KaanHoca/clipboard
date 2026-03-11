# ClipboardManager

A lightweight macOS menu bar app that keeps a history of everything you copy. Built with Swift and SwiftUI — no Xcode project required.

![macOS 13+](https://img.shields.io/badge/macOS-13%2B-blue)
![Swift](https://img.shields.io/badge/Swift-5.9-orange)

## Features

- Lives in the menu bar — click the clipboard icon to open
- Stores up to 30 recent clipboard entries (text and images)
- **Pin** important items to keep them at the top permanently
- Search through your clipboard history
- Click any row to copy it back to the clipboard
- Delete individual items or clear all at once
- **Persistent history** — survives app restarts and reboots
- **Launch at Login** — optional toggle to start automatically with macOS
- **Auto-cleanup** — unpinned items older than 7 days are automatically removed
- Lightweight — no background daemon, no Electron, no dependencies

## Getting Started

### Prerequisites

- macOS 13.0 or later
- Xcode Command Line Tools (`xcode-select --install`)

### Install & Run

Double-click **`Install and Run.command`** — it compiles the app from source and launches it automatically.

Or run it from the terminal:

```bash
cd /path/to/clipboard
./Install\ and\ Run.command
```

The compiled app bundle is placed at `ClipboardManager.app` in the project directory. You can move it to `/Applications` if you'd like.

## Project Structure

```
ClipboardManager/
├── ClipboardManagerApp.swift   # App entry point & menu bar setup
├── ClipboardStore.swift        # Clipboard monitoring, persistence & data model
├── ContentView.swift           # SwiftUI interface
└── Info.plist                  # App bundle configuration
```

## How It Works

The app polls the system clipboard every 0.5 seconds for changes. When new content is detected (text or image), it's added to the history list. Clipboard history is persisted as JSON in `~/Library/Application Support/ClipboardManager/`, with images stored as PNG files. Pinned items are always shown at the top and are exempt from auto-cleanup. The app runs as a menu bar accessory (`LSUIElement = true`), so it doesn't appear in the Dock.

## License

MIT

#!/bin/bash
set -e
cd "$(dirname "$0")"

if ! xcode-select -p &>/dev/null; then
    echo "Xcode Command Line Tools required. Installing..."
    xcode-select --install
    echo "After installation completes, double-click this file again."
    read -p "Press Enter to close..."
    exit 1
fi

SDK=$(xcrun --show-sdk-path)
ARCH=$(uname -m)

echo "Compiling..."
swiftc \
  -target ${ARCH}-apple-macosx13.0 \
  -sdk "$SDK" \
  -framework AppKit \
  -framework SwiftUI \
  -framework ServiceManagement \
  -parse-as-library \
  -O \
  -o ClipboardManager_bin \
  ClipboardManager/ClipboardStore.swift \
  ClipboardManager/ContentView.swift \
  ClipboardManager/ClipboardManagerApp.swift

echo "Building app bundle..."
mkdir -p ClipboardManager.app/Contents/MacOS
mkdir -p ClipboardManager.app/Contents/Resources
mv ClipboardManager_bin ClipboardManager.app/Contents/MacOS/ClipboardManager
cp ClipboardManager/Info.plist ClipboardManager.app/Contents/

echo "Launching..."
open ClipboardManager.app

echo ""
echo "ClipboardManager is ready! You can close this window."

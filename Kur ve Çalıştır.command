#!/bin/bash
set -e
cd "$(dirname "$0")"

if ! xcode-select -p &>/dev/null; then
    echo "Xcode Command Line Tools gerekli. Kuruluyor..."
    xcode-select --install
    echo "Kurulum tamamlandıktan sonra bu dosyayı tekrar çift tıkla."
    read -p "Kapatmak için Enter'a bas..."
    exit 1
fi

SDK=$(xcrun --show-sdk-path)
ARCH=$(uname -m)

echo "Derleniyor..."
swiftc \
  -target ${ARCH}-apple-macosx13.0 \
  -sdk "$SDK" \
  -framework AppKit \
  -framework SwiftUI \
  -parse-as-library \
  -O \
  -o ClipboardManager_bin \
  ClipboardManager/ClipboardStore.swift \
  ClipboardManager/ContentView.swift \
  ClipboardManager/ClipboardManagerApp.swift

echo "Uygulama oluşturuluyor..."
mkdir -p ClipboardManager.app/Contents/MacOS
mkdir -p ClipboardManager.app/Contents/Resources
mv ClipboardManager_bin ClipboardManager.app/Contents/MacOS/ClipboardManager
cp ClipboardManager/Info.plist ClipboardManager.app/Contents/

echo "Başlatılıyor..."
open ClipboardManager.app

echo ""
echo "ClipboardManager hazır! Bu pencereyi kapatabilirsin."

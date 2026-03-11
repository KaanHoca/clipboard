import AppKit
import SwiftUI

enum ClipContent: Equatable {
    case text(String)
    case image(NSImage)

    static func == (lhs: ClipContent, rhs: ClipContent) -> Bool {
        switch (lhs, rhs) {
        case (.text(let a), .text(let b)): return a == b
        case (.image, .image): return false
        default: return false
        }
    }
}

struct ClipItem: Identifiable {
    let id = UUID()
    let content: ClipContent
    let date: Date

    var preview: String {
        switch content {
        case .text(let s):
            let trimmed = s.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.count > 80 {
                return String(trimmed.prefix(80)) + "…"
            }
            return trimmed
        case .image:
            return "📷 Resim"
        }
    }

    var fullText: String? {
        if case .text(let s) = content { return s }
        return nil
    }
}

class ClipboardStore: ObservableObject {
    @Published var items: [ClipItem] = []
    private var timer: Timer?
    private var lastChangeCount: Int = 0
    private let maxItems = 30

    init() {
        lastChangeCount = NSPasteboard.general.changeCount
        startMonitoring()
    }

    func startMonitoring() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.checkClipboard()
        }
    }

    private func checkClipboard() {
        let pb = NSPasteboard.general
        guard pb.changeCount != lastChangeCount else { return }
        lastChangeCount = pb.changeCount

        // Resim kontrolü
        if let img = NSImage(pasteboard: pb), img.size.width > 0 {
            let item = ClipItem(content: .image(img), date: Date())
            DispatchQueue.main.async {
                self.items.insert(item, at: 0)
                if self.items.count > self.maxItems {
                    self.items = Array(self.items.prefix(self.maxItems))
                }
            }
            return
        }

        // Metin kontrolü
        if let str = pb.string(forType: .string), !str.isEmpty {
            // Aynı metni tekrar ekleme
            if case .text(let existing) = items.first?.content, existing == str {
                return
            }
            let item = ClipItem(content: .text(str), date: Date())
            DispatchQueue.main.async {
                self.items.insert(item, at: 0)
                if self.items.count > self.maxItems {
                    self.items = Array(self.items.prefix(self.maxItems))
                }
            }
        }
    }

    func copyToClipboard(_ item: ClipItem) {
        let pb = NSPasteboard.general
        pb.clearContents()
        switch item.content {
        case .text(let s):
            pb.setString(s, forType: .string)
        case .image(let img):
            if let tiff = img.tiffRepresentation {
                pb.setData(tiff, forType: .tiff)
            }
        }
        lastChangeCount = pb.changeCount
    }

    func remove(_ item: ClipItem) {
        items.removeAll { $0.id == item.id }
    }

    func clearAll() {
        items.removeAll()
    }
}

import AppKit
import SwiftUI
import ServiceManagement

// MARK: - Models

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
    let id: UUID
    let content: ClipContent
    let date: Date
    var pinned: Bool

    init(id: UUID = UUID(), content: ClipContent, date: Date, pinned: Bool = false) {
        self.id = id
        self.content = content
        self.date = date
        self.pinned = pinned
    }

    var preview: String {
        switch content {
        case .text(let s):
            let trimmed = s.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.count > 80 {
                return String(trimmed.prefix(80)) + "…"
            }
            return trimmed
        case .image:
            return "📷 Image"
        }
    }

    var fullText: String? {
        if case .text(let s) = content { return s }
        return nil
    }
}

// MARK: - Persistence

private struct SavedItem: Codable {
    let id: String
    let type: String
    let text: String?
    let imageFile: String?
    let date: Date
    let pinned: Bool
}

// MARK: - Store

class ClipboardStore: ObservableObject {
    @Published var items: [ClipItem] = []
    @Published var launchAtLogin: Bool = false
    private var timer: Timer?
    private var lastChangeCount: Int = 0
    private let maxItems = 30
    private let expirationDays = 7

    private static var storageDir: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return appSupport.appendingPathComponent("ClipboardManager", isDirectory: true)
    }

    private static var imagesDir: URL {
        storageDir.appendingPathComponent("images", isDirectory: true)
    }

    private static var historyFile: URL {
        storageDir.appendingPathComponent("history.json")
    }

    init() {
        loadHistory()
        purgeExpired()
        lastChangeCount = NSPasteboard.general.changeCount
        launchAtLogin = SMAppService.mainApp.status == .enabled
        startMonitoring()
    }

    // MARK: - Launch at Login

    func toggleLaunchAtLogin() {
        do {
            if launchAtLogin {
                try SMAppService.mainApp.unregister()
                launchAtLogin = false
            } else {
                try SMAppService.mainApp.register()
                launchAtLogin = true
            }
        } catch {
            print("Failed to update login item: \(error)")
        }
    }

    // MARK: - Monitoring

    func startMonitoring() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.checkClipboard()
        }
    }

    private func checkClipboard() {
        let pb = NSPasteboard.general
        guard pb.changeCount != lastChangeCount else { return }
        lastChangeCount = pb.changeCount

        // Check for image
        if let img = NSImage(pasteboard: pb), img.size.width > 0 {
            let item = ClipItem(content: .image(img), date: Date())
            DispatchQueue.main.async {
                self.insertItem(item)
            }
            return
        }

        // Check for text
        if let str = pb.string(forType: .string), !str.isEmpty {
            // Skip duplicate consecutive text
            let firstUnpinned = self.items.first { !$0.pinned }
            if case .text(let existing) = firstUnpinned?.content, existing == str {
                return
            }
            let item = ClipItem(content: .text(str), date: Date())
            DispatchQueue.main.async {
                self.insertItem(item)
            }
        }
    }

    private func insertItem(_ item: ClipItem) {
        // Insert after pinned items
        let insertIndex = items.firstIndex { !$0.pinned } ?? items.count
        items.insert(item, at: insertIndex)
        // Trim oldest unpinned items if over limit
        let unpinnedCount = items.filter { !$0.pinned }.count
        if unpinnedCount > maxItems {
            if let lastUnpinnedIndex = items.lastIndex(where: { !$0.pinned }) {
                let removed = items.remove(at: lastUnpinnedIndex)
                let imgFile = Self.imagesDir.appendingPathComponent("\(removed.id.uuidString).png")
                try? FileManager.default.removeItem(at: imgFile)
            }
        }
        saveHistory()
    }

    // MARK: - Pin

    func togglePin(_ item: ClipItem) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[index].pinned.toggle()
        // Re-sort: pinned first (preserving order within each group)
        let pinned = items.filter { $0.pinned }
        let unpinned = items.filter { !$0.pinned }
        items = pinned + unpinned
        saveHistory()
    }

    // MARK: - Expiration

    private func purgeExpired() {
        let cutoff = Date().addingTimeInterval(-Double(expirationDays) * 86400)
        let expired = items.filter { !$0.pinned && $0.date < cutoff }
        for item in expired {
            let imgFile = Self.imagesDir.appendingPathComponent("\(item.id.uuidString).png")
            try? FileManager.default.removeItem(at: imgFile)
        }
        items.removeAll { !$0.pinned && $0.date < cutoff }
        if !expired.isEmpty { saveHistory() }
    }

    // MARK: - Actions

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
        let imgFile = Self.imagesDir.appendingPathComponent("\(item.id.uuidString).png")
        try? FileManager.default.removeItem(at: imgFile)
        saveHistory()
    }

    func clearAll() {
        items.removeAll()
        try? FileManager.default.removeItem(at: Self.imagesDir)
        saveHistory()
    }

    // MARK: - Persistence

    private func saveHistory() {
        let fm = FileManager.default
        try? fm.createDirectory(at: Self.storageDir, withIntermediateDirectories: true)
        try? fm.createDirectory(at: Self.imagesDir, withIntermediateDirectories: true)

        let saved: [SavedItem] = items.map { item in
            switch item.content {
            case .text(let s):
                return SavedItem(id: item.id.uuidString, type: "text", text: s, imageFile: nil, date: item.date, pinned: item.pinned)
            case .image(let img):
                let filename = "\(item.id.uuidString).png"
                let fileURL = Self.imagesDir.appendingPathComponent(filename)
                if !fm.fileExists(atPath: fileURL.path) {
                    if let tiff = img.tiffRepresentation,
                       let bitmap = NSBitmapImageRep(data: tiff),
                       let png = bitmap.representation(using: .png, properties: [:]) {
                        try? png.write(to: fileURL)
                    }
                }
                return SavedItem(id: item.id.uuidString, type: "image", text: nil, imageFile: filename, date: item.date, pinned: item.pinned)
            }
        }

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(saved) {
            try? data.write(to: Self.historyFile)
        }
    }

    private func loadHistory() {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let data = try? Data(contentsOf: Self.historyFile),
              let saved = try? decoder.decode([SavedItem].self, from: data) else { return }

        items = saved.compactMap { entry in
            guard let uuid = UUID(uuidString: entry.id) else { return nil }

            if entry.type == "text", let text = entry.text {
                return ClipItem(id: uuid, content: .text(text), date: entry.date, pinned: entry.pinned)
            } else if entry.type == "image", let filename = entry.imageFile {
                let fileURL = Self.imagesDir.appendingPathComponent(filename)
                if let img = NSImage(contentsOf: fileURL) {
                    return ClipItem(id: uuid, content: .image(img), date: entry.date, pinned: entry.pinned)
                }
            }
            return nil
        }
    }
}

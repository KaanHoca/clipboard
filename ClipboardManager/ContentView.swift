import SwiftUI
import AppKit

struct ContentView: View {
    @StateObject private var store = ClipboardStore()
    @State private var filterText = ""
    @State private var copiedId: UUID?

    var filteredItems: [ClipItem] {
        if filterText.isEmpty { return store.items }
        return store.items.filter {
            $0.preview.localizedCaseInsensitiveContains(filterText)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Başlık
            HStack {
                Image(systemName: "doc.on.clipboard")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.secondary)
                Text("Pano Geçmişi")
                    .font(.system(size: 14, weight: .bold))
                Spacer()

                if !store.items.isEmpty {
                    Button(action: { store.clearAll() }) {
                        Text("Temizle")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(.red)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 10)

            // Arama
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
                TextField("Ara...", text: $filterText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12))
                if !filterText.isEmpty {
                    Button(action: { filterText = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(.tertiary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 8).fill(.quaternary))
            .padding(.horizontal, 16)
            .padding(.bottom, 10)

            Divider()

            // Liste
            if store.items.isEmpty {
                Spacer()
                VStack(spacing: 6) {
                    Image(systemName: "clipboard")
                        .font(.system(size: 24))
                        .foregroundStyle(.tertiary)
                    Text("Henüz bir şey kopyalanmadı")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                Spacer()
            } else if filteredItems.isEmpty {
                Spacer()
                VStack(spacing: 6) {
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.system(size: 24))
                        .foregroundStyle(.tertiary)
                    Text("Sonuç yok")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                Spacer()
            } else {
                ScrollView {
                    VStack(spacing: 2) {
                        ForEach(filteredItems) { item in
                            ClipRow(item: item, store: store, copiedId: $copiedId)
                        }
                    }
                    .padding(.vertical, 6)
                }
            }

            Divider()

            // Alt bar
            HStack {
                Text("\(store.items.count) kayıt")
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
                Spacer()
                Button("Kapat") { NSApp.terminate(nil) }
                    .font(.system(size: 10))
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .frame(width: 340, height: 460)
    }
}

struct ClipRow: View {
    let item: ClipItem
    @ObservedObject var store: ClipboardStore
    @Binding var copiedId: UUID?
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 10) {
            // İkon
            Group {
                switch item.content {
                case .text:
                    Image(systemName: "doc.text")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                case .image(let img):
                    Image(nsImage: img)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 28, height: 28)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                }
            }
            .frame(width: 28)

            // İçerik
            VStack(alignment: .leading, spacing: 2) {
                Text(item.preview)
                    .font(.system(size: 11, weight: .medium))
                    .lineLimit(2)
                Text(timeAgo(item.date))
                    .font(.system(size: 9))
                    .foregroundStyle(.tertiary)
            }

            Spacer()

            if copiedId == item.id {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(.green)
            } else if isHovered {
                HStack(spacing: 4) {
                    Button(action: { copyItem() }) {
                        Image(systemName: "doc.on.doc")
                            .font(.system(size: 13))
                            .foregroundStyle(.blue)
                    }
                    .buttonStyle(.plain)

                    Button(action: { store.remove(item) }) {
                        Image(systemName: "trash")
                            .font(.system(size: 13))
                            .foregroundStyle(.red.opacity(0.7))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(isHovered ? Color.primary.opacity(0.05) : .clear)
        )
        .onHover { isHovered = $0 }
    }

    func copyItem() {
        store.copyToClipboard(item)
        copiedId = item.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            if copiedId == item.id { copiedId = nil }
        }
    }

    func timeAgo(_ date: Date) -> String {
        let seconds = Int(-date.timeIntervalSinceNow)
        if seconds < 5 { return "şimdi" }
        if seconds < 60 { return "\(seconds) sn önce" }
        let minutes = seconds / 60
        if minutes < 60 { return "\(minutes) dk önce" }
        let hours = minutes / 60
        if hours < 24 { return "\(hours) sa önce" }
        return "\(hours / 24) gün önce"
    }
}

#Preview {
    ContentView()
}

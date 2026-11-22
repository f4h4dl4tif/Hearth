import SwiftUI
import AppKit

struct ConsumingView: View {
    @Environment(Store.self) private var store
    @Environment(Nav.self) private var nav
    @Environment(\.theme) private var t
    @State private var status: MediaStatus? = .enjoying
    @State private var search = ""
    @State private var editing: MediaItem?
    @State private var creating = false
    @State private var sharing: MediaItem?

    private var items: [MediaItem] {
        let q = search.lowercased().trimmingCharacters(in: .whitespaces)
        return store.data.media.filter {
            (nav.mediaFilter == nil || $0.type == nav.mediaFilter) &&
            (status == nil || $0.status == status) &&
            (q.isEmpty || $0.title.lowercased().contains(q) || $0.creator.lowercased().contains(q))
        }
    }

    var body: some View {
        @Bindable var nav = nav
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                PageHeader(title: "Consuming", subtitle: "A curated record of what you love. No algorithm.") {
                    PrimaryButton(title: "Add", symbol: "plus") { creating = true }
                }
                stats
                HStack(spacing: 8) {
                    Chip(title: "Everything", selected: nav.mediaFilter == nil) { nav.mediaFilter = nil }
                    ForEach(MediaType.allCases) { ty in
                        Chip(title: ty.plural, symbol: ty.symbol, selected: nav.mediaFilter == ty) { nav.mediaFilter = ty }
                    }
                    Spacer()
                }
                HStack {
                    Segmented(options: [MediaStatus?.none] + MediaStatus.allCases.map { Optional($0) }, selection: $status) { $0?.label ?? "All" }
                    Spacer()
                    HStack(spacing: 6) {
                        Image(systemName: "magnifyingglass").font(.system(size: 11)).foregroundStyle(t.muted)
                        TextField("Search", text: $search).textFieldStyle(.plain).font(t.f(12.5)).frame(width: 160)
                    }
                    .padding(.horizontal, 10).padding(.vertical, 7)
                    .background(Capsule().fill(t.subtle))
                }

                if items.isEmpty {
                    CardBox {
                        VStack(spacing: 10) {
                            Text("📚").font(.system(size: 34))
                            Text(store.data.media.isEmpty ? "Your shelf is empty." : "Nothing here yet.").font(t.quote(16)).foregroundStyle(t.text)
                            Text("Add the books, shows and games you're into.").font(t.f(13)).foregroundStyle(t.muted)
                            PrimaryButton(title: "Add something", symbol: "plus") { creating = true }
                        }
                        .frame(maxWidth: .infinity, minHeight: 260)
                    }
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 150, maximum: 190), spacing: 22, alignment: .top)], alignment: .leading, spacing: 26) {
                        ForEach(items) { item in tile(item) }
                    }
                }
            }
            .padding(.horizontal, 40)
            .padding(.top, 46)
            .padding(.bottom, 40)
            .frame(maxWidth: 1240)
            .frame(maxWidth: .infinity)
        }
        .sheet(item: $editing) { MediaEditor(item: $0, isNew: false).environment(\.theme, t) }
        .sheet(isPresented: $creating) {
            MediaEditor(item: MediaItem(title: "", type: nav.mediaFilter ?? .book, status: status ?? .enjoying), isNew: true).environment(\.theme, t)
        }
        .sheet(item: $sharing) { ShareCardSheet(item: $0).environment(\.theme, t) }
    }

    private var stats: some View {
        let year = Calendar.current.component(.year, from: Date())
        let finishedThisYear = store.data.media.filter { $0.status == .finished && $0.finishedAt.map { Calendar.current.component(.year, from: $0) == year } == true }
        let enjoying = store.data.media.filter { $0.status == .enjoying }.count
        let upNext = store.data.media.filter { $0.status == .upNext }.count
        return HStack(spacing: 14) {
            stat("\(enjoying)", "enjoying now")
            stat("\(upNext)", "up next")
            stat("\(finishedThisYear.count)", "finished in \(String(year))")
            Spacer()
        }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(value).font(t.f(18, .bold)).foregroundStyle(t.accent)
            Text(label).font(t.f(12.5)).foregroundStyle(t.muted)
        }
        .padding(.horizontal, 14).padding(.vertical, 8)
        .background(Capsule().fill(t.surface))
        .overlay(Capsule().strokeBorder(t.border, lineWidth: 1))
    }

    private func tile(_ item: MediaItem) -> some View {
        MediaTile(item: item) { editing = item }
            .contextMenu {
                Button("Edit…") { editing = item }
                Button("Share as Card…") { sharing = item }
                Menu("Move to") {
                    ForEach(MediaStatus.allCases) { s in
                        Button(s.label) { setStatus(item, s) }.disabled(item.status == s)
                    }
                }
                Divider()
                Button("Delete", role: .destructive) {
                    store.deleteImage(item.coverFile)
                    store.data.media.removeAll { $0.id == item.id }
                }
            }
    }

    private func setStatus(_ item: MediaItem, _ s: MediaStatus) {
        guard let i = store.data.media.firstIndex(where: { $0.id == item.id }) else { return }
        withAnimation {
            store.data.media[i].status = s
            store.data.media[i].finishedAt = s == .finished ? Date() : nil
        }
    }
}

struct MediaTile: View {
    @Environment(\.theme) private var t
    let item: MediaItem
    var onOpen: () -> Void
    @State private var hover = false

    var body: some View {
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: 8) {
                CoverView(item: item, corner: 10)
                    .scaleEffect(hover ? 1.025 : 1)
                    .shadow(color: .black.opacity(hover ? 0.18 : 0), radius: 10, y: 6)
                VStack(alignment: .leading, spacing: 3) {
                    Text(item.title).font(t.f(13, .semibold)).foregroundStyle(t.text).lineLimit(2).multilineTextAlignment(.leading)
                    if !item.creator.isEmpty { Text(item.creator).font(t.f(11.5)).foregroundStyle(t.muted).lineLimit(1) }
                    HStack(spacing: 6) {
                        if item.rating > 0 {
                            HStack(spacing: 1) {
                                ForEach(1...item.rating, id: \.self) { _ in Image(systemName: "star.fill").font(.system(size: 8.5)) }
                            }
                            .foregroundStyle(t.accent)
                        }
                        if !item.progress.isEmpty && item.status != .finished { Pill(text: item.progress) }
                    }
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
        .animation(.spring(duration: 0.25), value: hover)
    }
}

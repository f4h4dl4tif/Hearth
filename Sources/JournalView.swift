import SwiftUI
import AppKit

struct JournalView: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t
    @State private var selected: UUID?
    @State private var search = ""

    private var entries: [JournalEntry] {
        let q = search.trimmingCharacters(in: .whitespaces).lowercased()
        return store.data.journal
            .filter { q.isEmpty || $0.title.lowercased().contains(q) || $0.body.lowercased().contains(q) }
            .sorted { $0.date > $1.date }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            PageHeader(title: "Checking In", subtitle: "A quiet moment to notice how you're feeling.") {
                PrimaryButton(title: "New entry", symbol: "square.and.pencil") { newEntry() }
                    .keyboardShortcut("n", modifiers: .command)
            }
            HStack(alignment: .top, spacing: 22) {
                entryList.frame(width: 270)
                if let id = selected, store.data.journal.contains(where: { $0.id == id }) {
                    JournalEditor(entryID: id) { selected = nil }
                        .id(id)
                } else {
                    CardBox {
                        VStack(spacing: 14) {
                            Text("📓").font(.system(size: 40))
                            Text("Nothing to fill in, no streak to keep.").font(t.quote(16)).foregroundStyle(t.text)
                            Text("Write when you want to. It stays on this Mac.").font(t.f(13)).foregroundStyle(t.muted)
                            PrimaryButton(title: "Start writing", symbol: "square.and.pencil") { newEntry() }
                        }
                        .frame(maxWidth: .infinity, minHeight: 360)
                    }
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)
        }
        .padding(.horizontal, 40)
        .padding(.top, 46)
        .padding(.bottom, 30)
        .frame(maxWidth: 1240, maxHeight: .infinity, alignment: .top)
        .frame(maxWidth: .infinity)
        .onAppear { if selected == nil { selected = entries.first?.id } }
    }

    private var entryList: some View {
        CardBox(padding: 12) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass").font(.system(size: 11)).foregroundStyle(t.muted)
                    TextField("Search entries", text: $search).textFieldStyle(.plain).font(t.f(12.5))
                }
                .padding(.horizontal, 10).padding(.vertical, 7)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(t.subtle))

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 2, pinnedViews: []) {
                        let groups = Dictionary(grouping: entries) { Day.format($0.date, "MMMMyyyy") }
                        let order = entries.map { Day.format($0.date, "MMMMyyyy") }.reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
                        ForEach(order, id: \.self) { month in
                            SectionLabel(month, color: t.muted).padding(.horizontal, 8).padding(.top, 10).padding(.bottom, 4)
                            ForEach(groups[month] ?? []) { e in row(e) }
                        }
                        if entries.isEmpty {
                            EmptyHint(text: search.isEmpty ? "Your entries will live here." : "No entries match.").padding(.horizontal, 8)
                        }
                    }
                }
                .scrollIndicators(.never)
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private func row(_ e: JournalEntry) -> some View {
        let on = selected == e.id
        return Button { selected = e.id } label: {
            HStack(alignment: .top, spacing: 10) {
                VStack(spacing: 0) {
                    Text(Day.format(e.date, "d")).font(t.f(17, .bold)).foregroundStyle(on ? t.accent : t.text)
                    Text(Day.format(e.date, "EEE").uppercased()).font(t.f(9, .semibold)).foregroundStyle(t.muted)
                }
                .frame(width: 32)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 5) {
                        if let m = e.mood, Library.moods.indices.contains(m) { Text(Library.moods[m].emoji).font(.system(size: 11)) }
                        Text(e.title.isEmpty ? "Untitled" : e.title).font(t.f(13, .semibold)).foregroundStyle(t.text).lineLimit(1)
                    }
                    Text(e.body.isEmpty ? (e.prompt ?? "Empty entry") : e.body)
                        .font(t.f(11.5)).foregroundStyle(t.muted).lineLimit(2)
                }
                Spacer(minLength: 0)
                if !e.photos.isEmpty { Image(systemName: "photo").font(.system(size: 10)).foregroundStyle(t.muted) }
            }
            .padding(.horizontal, 8).padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(on ? t.accent.opacity(0.1) : .clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func newEntry() {
        let e = JournalEntry(prompt: Library.prompts.randomElement(), font: store.data.journal.sorted { $0.date > $1.date }.first?.font ?? .serif)
        store.data.journal.append(e)
        selected = e.id
        search = ""
    }
}

struct JournalEditor: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t
    let entryID: UUID
    var onDelete: () -> Void
    @State private var confirmDelete = false
    @State private var preview: NSImage?

    private var index: Int? { store.data.journal.firstIndex { $0.id == entryID } }

    var body: some View {
        if let i = index {
            editor(i)
        }
    }

    @ViewBuilder
    private func editor(_ i: Int) -> some View {
        @Bindable var store = store
        let e = store.data.journal[i]
        let paper = e.paperHex.isEmpty ? t.surface : Color(hex: e.paperHex)
        let darkPaper = e.paperHex == "#2A2926"
        let ink = e.inkHex.isEmpty ? (darkPaper ? Color(hex: "#EEEBE3") : (e.paperHex.isEmpty ? t.text : Color(hex: "#2B2A27"))) : Color(hex: e.inkHex)

        VStack(alignment: .leading, spacing: 0) {
            // Top bar
            HStack(spacing: 12) {
                DatePicker("", selection: $store.data.journal[i].date, displayedComponents: [.date, .hourAndMinute])
                    .labelsHidden().datePickerStyle(.field).fixedSize()
                Spacer()
                styleMenu(i)
                IconButton(symbol: "photo.badge.plus", size: 13, help: "Add photos") { addPhotos(i) }
                IconButton(symbol: "trash", size: 12, help: "Delete entry") { confirmDelete = true }
            }
            .padding(.bottom, 16)

            // Mood
            HStack(spacing: 8) {
                Text("How are you feeling?").font(t.f(12.5)).foregroundStyle(ink.opacity(0.6))
                ForEach(Library.moods.indices, id: \.self) { m in
                    let on = e.mood == m
                    Button { store.data.journal[i].mood = on ? nil : m } label: {
                        Text(Library.moods[m].emoji)
                            .font(.system(size: on ? 22 : 18))
                            .grayscale(on || e.mood == nil ? 0 : 0.9)
                            .opacity(on || e.mood == nil ? 1 : 0.55)
                            .frame(width: 32, height: 32)
                            .background(Circle().fill(on ? t.accent.opacity(0.15) : .clear))
                    }
                    .buttonStyle(.plain)
                    .help(Library.moods[m].label)
                    .animation(.spring(duration: 0.2), value: on)
                }
            }
            .padding(.bottom, 14)

            // Prompt
            HStack(alignment: .center, spacing: 10) {
                Rectangle().fill(t.accent).frame(width: 3).clipShape(Capsule())
                VStack(alignment: .leading, spacing: 2) {
                    Text("PROMPT").font(t.f(9.5, .semibold)).tracking(1.1).foregroundStyle(t.accent)
                    Text(e.prompt ?? "Write freely. Or shuffle for a prompt.").font(t.quote(14.5)).foregroundStyle(ink.opacity(0.8))
                }
                Spacer()
                IconButton(symbol: "shuffle", size: 11, help: "Another prompt") {
                    var next = Library.prompts.randomElement()
                    while next == e.prompt { next = Library.prompts.randomElement() }
                    store.data.journal[i].prompt = next
                }
                if e.prompt != nil {
                    IconButton(symbol: "xmark", size: 10, help: "No prompt") { store.data.journal[i].prompt = nil }
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.bottom, 16)

            TextField("Title", text: $store.data.journal[i].title)
                .textFieldStyle(.plain)
                .font(e.font.font(24, .bold))
                .foregroundStyle(ink)
                .padding(.bottom, 8)

            TextEditor(text: $store.data.journal[i].body)
                .font(e.font.font(16))
                .foregroundStyle(ink)
                .lineSpacing(5)
                .scrollContentBackground(.hidden)
                .frame(minHeight: 220, maxHeight: .infinity)
                .overlay(alignment: .topLeading) {
                    if e.body.isEmpty {
                        Text("Start writing…").font(e.font.font(16)).foregroundStyle(ink.opacity(0.35))
                            .padding(.leading, 5).allowsHitTesting(false)
                    }
                }

            if !e.photos.isEmpty {
                ScrollView(.horizontal) {
                    HStack(spacing: 10) {
                        ForEach(e.photos, id: \.self) { name in
                            if let img = store.image(name) {
                                Image(nsImage: img).resizable().scaledToFill()
                                    .frame(width: 110, height: 82)
                                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                    .onTapGesture { preview = img }
                                    .contextMenu {
                                        Button("Remove Photo", role: .destructive) {
                                            store.data.journal[i].photos.removeAll { $0 == name }
                                            store.deleteImage(name)
                                        }
                                    }
                            }
                        }
                    }
                }
                .scrollIndicators(.never)
                .padding(.top, 12)
            }

            HStack {
                Text("\(wordCount(e.body)) words").font(t.f(11)).foregroundStyle(ink.opacity(0.45))
                Spacer()
                Text("Saved on this Mac").font(t.f(11)).foregroundStyle(ink.opacity(0.45))
            }
            .padding(.top, 10)
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(paper))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(t.border, lineWidth: 1))
        .shadow(color: .black.opacity(t.isDark ? 0.22 : 0.035), radius: 12, y: 4)
        .dropDestination(for: URL.self) { urls, _ in
            let imgs = urls.compactMap { NSImage(contentsOf: $0) }
            store.data.journal[i].photos += imgs.compactMap { store.saveImage($0) }
            return !imgs.isEmpty
        }
        .confirmationDialog("Delete this entry?", isPresented: $confirmDelete) {
            Button("Delete", role: .destructive) {
                let photos = store.data.journal[i].photos
                store.data.journal.remove(at: i)
                photos.forEach { store.deleteImage($0) }
                onDelete()
            }
        } message: { Text("This can't be undone.") }
        .sheet(item: Binding(get: { preview.map(IdentifiedImage.init) }, set: { preview = $0?.image })) { w in
            VStack(spacing: 12) {
                Image(nsImage: w.image).resizable().scaledToFit().frame(maxWidth: 820, maxHeight: 620)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                HStack { Spacer(); SoftButton(title: "Close") { preview = nil }.keyboardShortcut(.cancelAction) }
            }
            .padding(20).background(t.surface)
        }
    }

    private func styleMenu(_ i: Int) -> some View {
        Menu {
            Picker("Font", selection: Binding(get: { store.data.journal[i].font }, set: { store.data.journal[i].font = $0 })) {
                ForEach(AppFont.allCases) { Text($0.label).tag($0) }
            }
            Picker("Ink", selection: Binding(get: { store.data.journal[i].inkHex }, set: { store.data.journal[i].inkHex = $0 })) {
                Text("Theme").tag("")
                Text("Charcoal").tag("#3B3A36")
                Text("Navy").tag("#2E5E8C")
                Text("Plum").tag("#7A3E5B")
                Text("Forest").tag("#3F6B4A")
                Text("Rust").tag("#9C5A2E")
            }
            Picker("Paper", selection: Binding(get: { store.data.journal[i].paperHex }, set: { store.data.journal[i].paperHex = $0 })) {
                Text("Theme").tag("")
                Text("Cream").tag("#FBF6EA")
                Text("Sage").tag("#F3F6F0")
                Text("Blush").tag("#F6F0F4")
                Text("Mist").tag("#EEF3F6")
                Text("Night").tag("#2A2926")
            }
        } label: {
            Label("Style", systemImage: "textformat").font(t.f(12.5)).foregroundStyle(t.muted)
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .help("Font, ink and paper for this entry")
    }

    private func addPhotos(_ i: Int) {
        let names = ImagePicker.pickMany().compactMap { store.saveImage($0) }
        store.data.journal[i].photos += names
    }

    private func wordCount(_ s: String) -> Int { s.split { $0.isWhitespace || $0.isNewline }.count }
}

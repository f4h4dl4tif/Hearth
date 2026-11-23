import SwiftUI
import AppKit

struct SettingsView: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t
    @State private var confirmReset = false
    @State private var importFailed = false
    @State private var newQuote = ""
    @State private var newAuthor = ""
    @State private var editingLink: QuickLink?
    @State private var editingCountdown: Countdown?
    @State private var addingLink = false
    @State private var addingCountdown = false

    var body: some View {
        @Bindable var store = store
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                PageHeader(title: "Settings", subtitle: "Make it feel like home.") { EmptyView() }

                CardBox {
                    VStack(alignment: .leading, spacing: 12) {
                        CardHeader("You")
                        HStack(spacing: 14) {
                            FieldLabel("Your name").frame(width: 110, alignment: .leading)
                            ThemedTextField(placeholder: "What should Hearth call you?", text: $store.data.settings.name).frame(maxWidth: 320)
                        }
                    }
                }

                appearance
                fonts
                homeLayout
                quotes
                linksAndCountdowns
                data
                about
            }
            .padding(.horizontal, 40)
            .padding(.top, 46)
            .padding(.bottom, 40)
            .frame(maxWidth: 1000)
            .frame(maxWidth: .infinity)
        }
        .sheet(item: $editingLink) { l in LinkEditor(link: l, isNew: false) { editingLink = nil }.environment(\.theme, t) }
        .sheet(item: $editingCountdown) { c in CountdownEditor(countdown: c, isNew: false) { editingCountdown = nil }.environment(\.theme, t) }
        .sheet(isPresented: $addingLink) { LinkEditor(link: QuickLink(name: "", url: ""), isNew: true) { addingLink = false }.environment(\.theme, t) }
        .sheet(isPresented: $addingCountdown) {
            CountdownEditor(countdown: Countdown(title: "", emoji: "🎉", date: Date().addingTimeInterval(7 * 86400)), isNew: true) { addingCountdown = false }.environment(\.theme, t)
        }
        .alert("That file couldn't be imported.", isPresented: $importFailed) { Button("OK") {} } message: {
            Text("Choose a Hearth backup (.json). Your current data was not changed.")
        }
        .confirmationDialog("Start fresh?", isPresented: $confirmReset) {
            Button("Erase everything", role: .destructive) {
                let name = store.data.settings.name
                for f in store.data.media.compactMap(\.coverFile) + store.data.journal.flatMap(\.photos) + [store.data.photo.file].compactMap({ $0 }) { store.deleteImage(f) }
                var fresh = DashboardData()
                fresh.settings.name = name
                fresh.settings.onboarded = true
                store.data = fresh
            }
        } message: { Text("This removes every task, entry, habit and photo. A backup export first is a good idea.") }
    }

    // MARK: Appearance

    private var appearance: some View {
        @Bindable var store = store
        return CardBox {
            VStack(alignment: .leading, spacing: 16) {
                CardHeader("Appearance")
                HStack {
                    FieldLabel("Mode").frame(width: 110, alignment: .leading)
                    Segmented(options: AppearanceMode.allCases, selection: $store.data.settings.appearance) { $0.label }
                }
                GlassThemeRow()
                ForEach([Palette.Group.everyday, .seasonal], id: \.self) { group in
                    VStack(alignment: .leading, spacing: 10) {
                        FieldLabel(group.rawValue)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 128), spacing: 12)], spacing: 12) {
                            ForEach(Palette.all.filter { $0.group == group }) { p in
                                PaletteTile(name: p.name, emoji: p.emoji, light: p.light, dark: p.dark, selected: store.data.settings.paletteID == p.id) {
                                    withAnimation(.easeInOut(duration: 0.25)) { store.data.settings.paletteID = p.id }
                                }
                            }
                            if group == .everyday {
                                PaletteTile(name: "Custom", emoji: "🎨", light: store.data.settings.customLight, dark: store.data.settings.customDark,
                                            selected: store.data.settings.paletteID == "custom") {
                                    withAnimation { store.data.settings.paletteID = "custom" }
                                }
                            }
                        }
                    }
                }
                if store.data.settings.paletteID == "custom" { customEditor }
            }
        }
    }

    private var customEditor: some View {
        @Bindable var store = store
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                FieldLabel("Build your own palette")
                Spacer()
                Menu("Start from…") {
                    ForEach(Palette.all) { p in
                        Button(p.name) { store.data.settings.customLight = p.light; store.data.settings.customDark = p.dark }
                    }
                }
                .menuStyle(.borderlessButton).fixedSize().font(t.f(12))
            }
            HStack(alignment: .top, spacing: 30) {
                swatchColumn("Light", $store.data.settings.customLight)
                swatchColumn("Dark", $store.data.settings.customDark)
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(t.subtle))
    }

    private func swatchColumn(_ title: String, _ s: Binding<Swatch>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(t.f(12.5, .semibold)).foregroundStyle(t.text)
            colorRow("Background", s.bg)
            colorRow("Cards", s.surface)
            colorRow("Sidebar", s.sidebar)
            colorRow("Sidebar icons", s.sidebarIcon)
            colorRow("Text", s.text)
            colorRow("Soft text", s.muted)
            colorRow("Accent", s.accent)
            colorRow("Borders", s.border)
            colorRow("Banner", s.banner)
        }
        .frame(width: 220)
    }

    private func colorRow(_ label: String, _ hex: Binding<String>) -> some View {
        HStack {
            Text(label).font(t.f(12)).foregroundStyle(t.muted)
            Spacer()
            ColorPicker("", selection: Binding(get: { Color(hex: hex.wrappedValue) }, set: { hex.wrappedValue = $0.hexString }), supportsOpacity: false)
                .labelsHidden()
        }
    }

    // MARK: Fonts

    private var fonts: some View {
        CardBox {
            VStack(alignment: .leading, spacing: 14) {
                CardHeader("Font")
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 12)], spacing: 12) {
                    ForEach(AppFont.allCases) { f in
                        let on = store.data.settings.font == f
                        Button { store.data.settings.font = f } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Aa").font(f.font(24, .bold)).foregroundStyle(t.text)
                                Text(f.label).font(f.font(12.5)).foregroundStyle(t.muted)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(on ? t.accent.opacity(0.1) : t.bg))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(on ? t.accent : t.border, lineWidth: on ? 1.5 : 1))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: Home layout

    private var homeLayout: some View {
        CardBox {
            VStack(alignment: .leading, spacing: 6) {
                CardHeader("Home cards")
                Text("Choose which cards appear on Home and in what order. Cards flow left, right, left…").font(t.f(12)).foregroundStyle(t.muted).padding(.bottom, 6)
                ForEach(Array(store.data.settings.homeCards.enumerated()), id: \.element) { idx, card in
                    let hidden = store.data.settings.hiddenCards.contains(card)
                    HoverRow { _ in
                        HStack(spacing: 10) {
                            Image(systemName: card.symbol).font(.system(size: 12)).foregroundStyle(t.accent).frame(width: 20)
                            Text(card.label).font(t.f(13)).foregroundStyle(hidden ? t.muted : t.text)
                            Spacer()
                            IconButton(symbol: "chevron.up", size: 10, help: "Move up") { moveCard(idx, -1) }.disabled(idx == 0)
                            IconButton(symbol: "chevron.down", size: 10, help: "Move down") { moveCard(idx, 1) }.disabled(idx == store.data.settings.homeCards.count - 1)
                            Toggle("", isOn: Binding(get: { !hidden }, set: { show in
                                if show { store.data.settings.hiddenCards.removeAll { $0 == card } } else { store.data.settings.hiddenCards.append(card) }
                            }))
                            .toggleStyle(.switch).controlSize(.small).labelsHidden()
                        }
                    }
                }
                .padding(.horizontal, -8)
            }
        }
    }

    private func moveCard(_ i: Int, _ d: Int) {
        let j = i + d
        guard j >= 0, j < store.data.settings.homeCards.count else { return }
        withAnimation { store.data.settings.homeCards.swapAt(i, j) }
    }

    // MARK: Quotes

    private var quotes: some View {
        @Bindable var store = store
        return CardBox {
            VStack(alignment: .leading, spacing: 10) {
                CardHeader("Quotes")
                Toggle("Only show my own quotes", isOn: $store.data.settings.onlyMyQuotes)
                    .toggleStyle(.switch).controlSize(.small).font(t.f(12.5))
                    .disabled(store.data.quotes.isEmpty)
                ForEach(store.data.quotes) { q in
                    HStack {
                        Text("“\(q.text)”").font(t.quote(13)).foregroundStyle(t.text)
                        Text("— \(q.author)").font(t.f(11.5)).foregroundStyle(t.muted)
                        Spacer()
                        IconButton(symbol: "trash", size: 11, help: "Remove") { store.data.quotes.removeAll { $0.id == q.id } }
                    }
                }
                HStack(spacing: 10) {
                    ThemedTextField(placeholder: "A line that keeps you going", text: $newQuote)
                    ThemedTextField(placeholder: "Who said it", text: $newAuthor).frame(width: 170)
                    SoftButton(title: "Add", symbol: "plus") {
                        let q = newQuote.trimmingCharacters(in: .whitespaces)
                        guard !q.isEmpty else { return }
                        store.data.quotes.append(Quote(text: q, author: newAuthor.isEmpty ? "Me" : newAuthor))
                        newQuote = ""; newAuthor = ""
                    }
                }
            }
        }
    }

    // MARK: Links & countdowns

    private var linksAndCountdowns: some View {
        HStack(alignment: .top, spacing: 22) {
            CardBox {
                VStack(alignment: .leading, spacing: 6) {
                    CardHeader(title: "Quick links") { IconButton(symbol: "plus", size: 11, help: "Add") { addingLink = true } }
                    if store.data.quickLinks.isEmpty { EmptyHint(text: "No links yet.") }
                    ForEach(store.data.quickLinks) { l in
                        HoverRow { _ in
                            HStack {
                                Text(l.emoji.isEmpty ? "🔗" : l.emoji)
                                VStack(alignment: .leading, spacing: 0) {
                                    Text(l.name).font(t.f(13)).foregroundStyle(t.text)
                                    Text(l.url).font(t.f(11)).foregroundStyle(t.muted).lineLimit(1)
                                }
                                Spacer()
                                IconButton(symbol: "pencil", size: 11, help: "Edit") { editingLink = l }
                                IconButton(symbol: "trash", size: 11, help: "Remove") { store.data.quickLinks.removeAll { $0.id == l.id } }
                            }
                        }
                    }
                    .padding(.horizontal, -8)
                }
            }
            CardBox {
                VStack(alignment: .leading, spacing: 6) {
                    CardHeader(title: "Countdowns") { IconButton(symbol: "plus", size: 11, help: "Add") { addingCountdown = true } }
                    if store.data.countdowns.isEmpty { EmptyHint(text: "Nothing to count down to yet.") }
                    ForEach(store.data.countdowns.sorted { $0.date < $1.date }) { c in
                        HoverRow { _ in
                            HStack {
                                Text(c.emoji)
                                VStack(alignment: .leading, spacing: 0) {
                                    Text(c.title).font(t.f(13)).foregroundStyle(t.text)
                                    Text(Day.format(c.date, "EEEdMMMMyyyy")).font(t.f(11)).foregroundStyle(t.muted)
                                }
                                Spacer()
                                IconButton(symbol: "pencil", size: 11, help: "Edit") { editingCountdown = c }
                                IconButton(symbol: "trash", size: 11, help: "Remove") { store.data.countdowns.removeAll { $0.id == c.id } }
                            }
                        }
                    }
                    .padding(.horizontal, -8)
                }
            }
        }
    }

    // MARK: Data

    private var data: some View {
        CardBox {
            VStack(alignment: .leading, spacing: 12) {
                CardHeader("Your data")
                Text("Everything lives in one file on this Mac. No account, no cloud, no tracking.").font(t.f(12.5)).foregroundStyle(t.muted)
                HStack(spacing: 8) {
                    Image(systemName: "internaldrive").foregroundStyle(t.accent)
                    Text(store.fileURL.path.replacingOccurrences(of: NSHomeDirectory(), with: "~"))
                        .font(.system(size: 12, design: .monospaced)).foregroundStyle(t.text).textSelection(.enabled)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(t.bg))
                HStack(spacing: 8) {
                    SoftButton(title: "Show in Finder", symbol: "folder") { store.revealInFinder() }
                    SoftButton(title: "Export backup…", symbol: "square.and.arrow.up") { store.exportBackup() }
                    SoftButton(title: "Import backup…", symbol: "square.and.arrow.down") { if !store.importBackup() { importFailed = true } }
                    Spacer()
                    SoftButton(title: "Erase everything…", symbol: "trash", role: .destructive) { confirmReset = true }
                }
                Text("Backups contain your text and settings. Photos stay in the images folder next to the data file.").font(t.f(11.5)).foregroundStyle(t.muted)
            }
        }
    }

    private var about: some View {
        CardBox {
            HStack(spacing: 16) {
                HearthLogo(size: 46, accent: t.accent)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Hearth").font(t.f(16, .bold)).foregroundStyle(t.text)
                    Text("Version \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0") · No cloud. No subscriptions. No AI noise.")
                        .font(t.f(12)).foregroundStyle(t.muted)
                }
                Spacer()
            }
        }
    }
}

struct PaletteTile: View {
    @Environment(\.theme) private var t
    let name: String
    let emoji: String
    let light: Swatch
    let dark: Swatch
    let selected: Bool
    var action: () -> Void
    @State private var hover = false

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 0) {
                    mini(light)
                    mini(dark)
                }
                .frame(height: 54)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                HStack(spacing: 5) {
                    Text(emoji).font(.system(size: 11))
                    Text(name).font(t.f(12, selected ? .semibold : .regular)).foregroundStyle(t.text).lineLimit(1)
                    Spacer(minLength: 0)
                    if selected { Image(systemName: "checkmark.circle.fill").font(.system(size: 11)).foregroundStyle(t.accent) }
                }
            }
            .padding(8)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(hover ? t.subtle : .clear))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(selected ? t.accent : t.border, lineWidth: selected ? 1.5 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
    }

    private func mini(_ s: Swatch) -> some View {
        HStack(spacing: 0) {
            Color(hex: s.sidebar).frame(width: 10)
            ZStack(alignment: .topLeading) {
                Color(hex: s.bg)
                VStack(alignment: .leading, spacing: 3) {
                    RoundedRectangle(cornerRadius: 1.5).fill(Color(hex: s.text)).frame(width: 18, height: 3)
                    RoundedRectangle(cornerRadius: 3).fill(Color(hex: s.surface))
                        .overlay(alignment: .topLeading) { Circle().fill(Color(hex: s.accent)).frame(width: 5, height: 5).padding(3) }
                }
                .padding(5)
            }
        }
    }
}

// MARK: - Welcome

struct WelcomeView: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t
    @State private var name = ""
    @State private var examples = true
    @State private var palette = "default"

    var body: some View {
        VStack(spacing: 22) {
            HearthLogo(size: 64, accent: t.accent)
            VStack(spacing: 8) {
                Text("Welcome to Hearth").font(t.f(28, .bold)).foregroundStyle(t.text)
                Text("A warm home for your to-dos, thoughts and favourite things.\nIt lives quietly on this Mac. No account, no cloud.")
                    .font(t.quote(14.5)).foregroundStyle(t.muted).multilineTextAlignment(.center)
            }
            VStack(alignment: .leading, spacing: 8) {
                FieldLabel("What should we call you?")
                ThemedTextField(placeholder: "Your name", text: $name, size: 15)
            }
            .frame(width: 340)
            VStack(alignment: .leading, spacing: 8) {
                FieldLabel("Pick a palette (you can change it any time)")
                HStack(spacing: 10) {
                    ForEach(["default", "slate", "rose", "dusk", "botanical", "tide"], id: \.self) { id in
                        let p = Palette.find(id)
                        Button { palette = id; store.data.settings.paletteID = id } label: {
                            VStack(spacing: 4) {
                                Circle().fill(Color(hex: p.light.accent)).frame(width: 26, height: 26)
                                    .overlay(Circle().strokeBorder(t.text, lineWidth: palette == id ? 2 : 0).padding(-3))
                                Text(p.name).font(t.f(10.5)).foregroundStyle(t.muted)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            Toggle("Start with a few examples so it doesn't feel empty", isOn: $examples).toggleStyle(.checkbox).font(t.f(12.5))
            PrimaryButton(title: "Make it mine", symbol: "arrow.right") { finish() }
                .keyboardShortcut(.defaultAction)
        }
        .padding(40)
        .frame(width: 520)
        .background(t.surface)
        .onAppear { name = store.data.settings.name; palette = store.data.settings.paletteID }
    }

    private func finish() {
        if examples { Library.seed(into: &store.data) }
        store.data.settings.name = name.trimmingCharacters(in: .whitespaces)
        store.data.settings.onboarded = true
        store.saveNow()
    }
}

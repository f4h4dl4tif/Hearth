import SwiftUI
import AppKit

struct HomeView: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HomeHeader()
                CountdownBanner()
                TopThreeRow()
                columns
            }
            .padding(.horizontal, 40)
            .padding(.top, 46)
            .padding(.bottom, 40)
            .frame(maxWidth: 1240)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.automatic)
    }

    private var columns: some View {
        let hidden = Set(store.data.settings.hiddenCards)
        let cards = store.data.settings.homeCards.filter { !hidden.contains($0) }
        let left = cards.enumerated().filter { $0.offset % 2 == 0 }.map(\.element)
        let right = cards.enumerated().filter { $0.offset % 2 == 1 }.map(\.element)
        return HStack(alignment: .top, spacing: 22) {
            VStack(spacing: 22) { ForEach(left) { HomeCardView(card: $0) } }
            VStack(spacing: 22) { ForEach(right) { HomeCardView(card: $0) } }
        }
    }
}

struct HomeCardView: View {
    let card: HomeCard
    var body: some View {
        switch card {
        case .enjoying: EnjoyingCard()
        case .plate: PlateCard()
        case .habits: HabitsCard()
        case .notes: NotesCard()
        case .countdowns: CountdownsCard()
        case .links: LinksCard()
        case .photo: PhotoCardView()
        case .focus: FocusMiniCard()
        }
    }
}

// MARK: - Header

struct HomeHeader: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { ctx in
            HStack(alignment: .top, spacing: 30) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 14) {
                        Text("\(greeting(ctx.date)), \(dayEmoji(ctx.date))").font(t.f(13)).foregroundStyle(t.muted)
                        Text(Day.format(ctx.date, "EEEEdMMMM")).font(t.f(12)).foregroundStyle(t.muted.opacity(0.75))
                    }
                    Text(store.data.settings.name.isEmpty ? "Friend" : store.data.settings.name)
                        .font(t.f(42, .bold))
                        .foregroundStyle(t.text)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                .padding(.top, 4)
                Spacer(minLength: 20)
                QuoteCard().frame(maxWidth: 560)
            }
        }
    }

    private func greeting(_ d: Date) -> String {
        switch Calendar.current.component(.hour, from: d) {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        case 17..<22: return "Good evening"
        default: return "Hello, night owl"
        }
    }

    private func dayEmoji(_ d: Date) -> String {
        switch Calendar.current.component(.hour, from: d) {
        case 5..<11: return "☀️"
        case 11..<17: return "🌤"
        case 17..<20: return "🌇"
        default: return "🌙"
        }
    }
}

struct QuoteCard: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t
    @State private var hover = false

    var body: some View {
        let q = store.quoteOfTheDay
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 8) {
                Text("“\(q.text)”").font(t.quote(15)).foregroundStyle(t.text.opacity(0.85)).fixedSize(horizontal: false, vertical: true)
                Text("— \(q.author)").font(t.f(11)).foregroundStyle(t.muted)
            }
            Spacer(minLength: 8)
            IconButton(symbol: "arrow.triangle.2.circlepath", size: 10, help: "Another quote") {
                withAnimation(.easeInOut(duration: 0.2)) { store.data.settings.quoteOffset += 1 }
            }
            .opacity(hover ? 1 : 0)
        }
        .padding(.horizontal, 18).padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(t.surface))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(t.border, lineWidth: 1))
        .onHover { hover = $0 }
    }
}

// MARK: - Countdown banner

struct CountdownBanner: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { ctx in
            if let c = next(ctx.date) {
                HStack(spacing: 14) {
                    Text(c.emoji.isEmpty ? "⏳" : c.emoji).font(.system(size: 22))
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(c.title.uppercased()) · \(Day.format(c.date, "EEEdMMMMhmma").uppercased())")
                            .font(t.f(10.5, .semibold)).tracking(0.8).foregroundStyle(t.muted)
                        HStack(spacing: 8) {
                            if !c.note.isEmpty { Text(c.note).font(t.f(14, .semibold)).foregroundStyle(t.text) }
                            Text(Day.relative(to: c.date, now: ctx.date)).font(t.f(12.5)).foregroundStyle(t.muted)
                        }
                    }
                    Spacer()
                    IconButton(symbol: "xmark", size: 10, help: "Hide this banner") {
                        withAnimation {
                            if let i = store.data.countdowns.firstIndex(where: { $0.id == c.id }) { store.data.countdowns[i].dismissedBanner = true }
                        }
                    }
                }
                .padding(.horizontal, 18).padding(.vertical, 13)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(t.banner))
                .overlay(alignment: .leading) {
                    UnevenRoundedRectangle(topLeadingRadius: 12, bottomLeadingRadius: 12).fill(t.accent).frame(width: 4)
                }
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(t.border.opacity(0.6), lineWidth: 1))
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    /// The soonest countdown within the next 7 days that still wants a banner.
    private func next(_ now: Date) -> Countdown? {
        store.data.countdowns
            .filter { $0.showBanner && !$0.dismissedBanner && $0.date > now.addingTimeInterval(-3600) && $0.date < now.addingTimeInterval(7 * 86400) }
            .min { $0.date < $1.date }
    }
}

// MARK: - Today's Top 3

struct TopThreeRow: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t
    @State private var adding = false
    @State private var draft = ""
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 10) {
            Text("TODAY'S TOP 3").font(t.f(10.5, .semibold)).tracking(1.2).foregroundStyle(t.muted)
                .padding(.trailing, 4)
            ForEach(store.data.topThree) { item in TopChip(item: item) }
            if store.data.topThree.count < 3 {
                if adding {
                    TextField("What matters today?", text: $draft)
                        .textFieldStyle(.plain)
                        .font(t.f(12.5))
                        .focused($focused)
                        .frame(width: 180)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Capsule().fill(t.surface))
                        .overlay(Capsule().strokeBorder(t.accent.opacity(0.5), lineWidth: 1))
                        .onSubmit {
                            store.addTopThree(draft); draft = ""
                            if store.data.topThree.count >= 3 { adding = false } else { focused = true }
                        }
                        .onExitCommand { adding = false; draft = "" }
                        .onChange(of: focused) { _, f in if !f && draft.isEmpty { adding = false } }
                } else {
                    Button {
                        adding = true
                        DispatchQueue.main.async { focused = true }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "plus").font(.system(size: 10, weight: .semibold))
                            Text(store.data.topThree.isEmpty ? "Add what matters today" : "Add").font(t.f(12.5))
                        }
                        .foregroundStyle(t.muted)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .overlay(Capsule().strokeBorder(t.border, style: StrokeStyle(lineWidth: 1, dash: [3, 3])))
                        .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            Spacer()
        }
    }
}

struct TopChip: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t
    let item: TopItem
    @State private var hover = false

    var body: some View {
        HStack(spacing: 7) {
            CheckCircle(done: item.done, size: 15) {
                if let i = store.data.topThree.firstIndex(where: { $0.id == item.id }) { store.data.topThree[i].done.toggle() }
            }
            Text(item.title)
                .font(t.f(12.5))
                .strikethrough(item.done, color: t.muted)
                .foregroundStyle(item.done ? t.muted : t.text)
                .lineLimit(1)
            Button {
                withAnimation { store.data.topThree.removeAll { $0.id == item.id } }
            } label: {
                Image(systemName: "xmark").font(.system(size: 8.5, weight: .semibold)).foregroundStyle(t.muted)
            }
            .buttonStyle(.plain)
            .opacity(hover ? 1 : 0.55)
        }
        .padding(.leading, 7).padding(.trailing, 11).padding(.vertical, 5)
        .background(Capsule().fill(t.surface))
        .overlay(Capsule().strokeBorder(t.border, lineWidth: 1))
        .onHover { hover = $0 }
    }
}

// MARK: - Currently Enjoying

struct EnjoyingCard: View {
    @Environment(Store.self) private var store
    @Environment(Nav.self) private var nav
    @Environment(\.theme) private var t
    @State private var editing: MediaItem?
    @State private var creating = false

    var body: some View {
        let items = Array(store.data.media.filter { $0.status == .enjoying }.prefix(4))
        CardBox {
            VStack(alignment: .leading, spacing: 0) {
                CardHeader(title: "Currently Enjoying") {
                    IconButton(symbol: "plus", size: 11, help: "Add something you're into") { creating = true }
                }
                if items.isEmpty {
                    EmptyHint(text: "Nothing yet. Add a book, show or game you're into.")
                } else {
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(items) { item in
                            Button { editing = item } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    CoverView(item: item, corner: 6)
                                    Text(item.title).font(t.f(11)).foregroundStyle(t.text).lineLimit(2).multilineTextAlignment(.leading)
                                }
                                .frame(maxWidth: .infinity, alignment: .topLeading)
                            }
                            .buttonStyle(.plain)
                        }
                        ForEach(0..<(4 - items.count), id: \.self) { _ in Color.clear.frame(maxWidth: .infinity) }
                    }
                }
                LinkButton("See all") { nav.go(.consuming) }.padding(.top, 14)
            }
        }
        .sheet(item: $editing) { item in MediaEditor(item: item, isNew: false).environment(\.theme, t) }
        .sheet(isPresented: $creating) { MediaEditor(item: MediaItem(title: ""), isNew: true).environment(\.theme, t) }
    }
}

// MARK: - On Your Plate

struct PlateCard: View {
    @Environment(Store.self) private var store
    @Environment(Nav.self) private var nav
    @Environment(\.theme) private var t

    var body: some View {
        let tasks = store.data.tasks.filter { !$0.done }
            .sorted { a, b in
                if a.starred != b.starred { return a.starred }
                return a.order < b.order
            }
        CardBox {
            VStack(alignment: .leading, spacing: 0) {
                CardHeader("On Your Plate")
                if tasks.isEmpty {
                    EmptyHint(text: "Your plate is clear. Enjoy it.")
                }
                VStack(spacing: 1) {
                    ForEach(tasks.prefix(6)) { task in PlateRow(task: task) }
                }
                .padding(.horizontal, -8)
                AddField(placeholder: "Add a task…") { store.addTask($0, list: nav.selectedListID) }
                    .padding(.horizontal, -10).padding(.top, 4)
                HStack {
                    LinkButton("See all") { nav.go(.working, work: .tasks) }
                    Spacer()
                    if tasks.count > 6 { Text("+\(tasks.count - 6) more").font(t.f(11)).foregroundStyle(t.muted) }
                }
                .padding(.top, 10)
            }
        }
    }
}

struct PlateRow: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t
    let task: TaskItem

    var body: some View {
        HoverRow { hover in
            HStack(alignment: .firstTextBaseline, spacing: 9) {
                CheckSquare(done: task.done) { store.toggleTask(task.id) }
                    .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 3 }
                ListBadge(list: store.list(task.listID))
                    .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 4 }
                if task.starred {
                    Image(systemName: "star.fill").font(.system(size: 10)).foregroundStyle(t.accent)
                }
                Text(task.title).font(t.f(13)).foregroundStyle(t.text).lineLimit(2)
                Spacer(minLength: 6)
                if let due = task.due { DuePill(date: due) }
            }
        }
    }
}

struct DuePill: View {
    @Environment(\.theme) private var t
    let date: Date
    var body: some View {
        let overdue = date < Calendar.current.startOfDay(for: Date())
        let today = Calendar.current.isDateInToday(date)
        Pill(text: today ? "Today" : Day.format(date, "dMMMM"), tint: overdue ? .red.opacity(0.8) : (today ? t.accent : nil))
    }
}

// MARK: - Habits

struct HabitsCard: View {
    @Environment(Store.self) private var store
    @Environment(Nav.self) private var nav
    @Environment(\.theme) private var t

    var body: some View {
        let habits = store.visibleHabits
        let done = habits.filter { $0.isDone() }.count
        CardBox {
            VStack(alignment: .leading, spacing: 0) {
                CardHeader("Habits")
                Text("\(done)/\(habits.count) TODAY").font(t.f(10.5, .semibold)).tracking(0.8).foregroundStyle(t.muted).padding(.bottom, 8)
                if habits.isEmpty { EmptyHint(text: "Add a small daily habit to get started.") }
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(habits) { h in
                        HoverRow { _ in
                            HStack(spacing: 9) {
                                CheckCircle(done: h.isDone()) { store.toggleHabit(h.id) }
                                Text(h.emoji).font(.system(size: 12))
                                Text(h.name).font(t.f(13))
                                    .strikethrough(h.isDone(), color: t.muted)
                                    .foregroundStyle(h.isDone() ? t.muted : t.text)
                                Spacer()
                            }
                        }
                    }
                }
                .padding(.horizontal, -8)
                LinkButton("Manage habits") { nav.go(.working, work: .habits) }.padding(.top, 12)
            }
        }
    }
}

// MARK: - Notes

struct NotesCard: View {
    var body: some View {
        CardBox {
            VStack(alignment: .leading, spacing: 0) {
                CardHeader("Notes")
                NotesEditor()
            }
        }
    }
}

// MARK: - Countdowns

struct CountdownsCard: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t
    @State private var showAdd = false
    @State private var editing: Countdown?

    var body: some View {
        let upcoming = store.data.countdowns.filter { $0.date > Date().addingTimeInterval(-86400) }.sorted { $0.date < $1.date }
        CardBox {
            VStack(alignment: .leading, spacing: 0) {
                CardHeader(title: "Countdowns") {
                    IconButton(symbol: "plus", size: 11, help: "Add a countdown") { showAdd = true }
                        .popover(isPresented: $showAdd, arrowEdge: .bottom) {
                            CountdownEditor(countdown: Countdown(title: "", emoji: "🎉", date: Date().addingTimeInterval(86400 * 7)), isNew: true) { showAdd = false }
                                .environment(\.theme, t)
                        }
                }
                if upcoming.isEmpty { EmptyHint(text: "Something to look forward to? Add it here.") }
                VStack(spacing: 2) {
                    ForEach(upcoming.prefix(5)) { c in
                        HoverRow { _ in
                            HStack(spacing: 11) {
                                Text(c.emoji).font(.system(size: 18))
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(c.title).font(t.f(13, .medium)).foregroundStyle(t.text)
                                    Text(Day.format(c.date, "EEEdMMMM")).font(t.f(11)).foregroundStyle(t.muted)
                                }
                                Spacer()
                                let d = Day.daysUntil(c.date)
                                VStack(alignment: .trailing, spacing: 0) {
                                    Text(d <= 0 ? "Today" : "\(d)").font(t.f(d <= 0 ? 13 : 18, .bold)).foregroundStyle(t.accent)
                                    if d > 0 { Text(d == 1 ? "day" : "days").font(t.f(10)).foregroundStyle(t.muted) }
                                }
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture { editing = c }
                    }
                }
                .padding(.horizontal, -8)
            }
        }
        .sheet(item: $editing) { c in
            CountdownEditor(countdown: c, isNew: false) { editing = nil }.environment(\.theme, t)
        }
    }
}

// MARK: - Quick links

struct LinksCard: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t
    @State private var showAdd = false

    var body: some View {
        CardBox {
            VStack(alignment: .leading, spacing: 0) {
                CardHeader(title: "Quick Links") {
                    IconButton(symbol: "plus", size: 11, help: "Add a link") { showAdd = true }
                        .popover(isPresented: $showAdd, arrowEdge: .bottom) {
                            LinkEditor(link: QuickLink(name: "", url: ""), isNew: true) { showAdd = false }.environment(\.theme, t)
                        }
                }
                if store.data.quickLinks.isEmpty { EmptyHint(text: "Pin your favourite sites for one-click access.") }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 78), spacing: 10)], spacing: 12) {
                    ForEach(store.data.quickLinks) { link in LinkTile(link: link) }
                }
            }
        }
    }
}

struct LinkTile: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t
    let link: QuickLink
    @State private var hover = false
    @State private var editing = false

    var body: some View {
        Button { open() } label: {
            VStack(spacing: 6) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous).fill(t.accent.opacity(hover ? 0.18 : 0.1))
                    if link.emoji.isEmpty {
                        Text(String(link.name.prefix(1)).uppercased()).font(t.f(18, .bold)).foregroundStyle(t.accent)
                    } else {
                        Text(link.emoji).font(.system(size: 20))
                    }
                }
                .frame(width: 46, height: 46)
                .scaleEffect(hover ? 1.05 : 1)
                Text(link.name).font(t.f(11)).foregroundStyle(t.text).lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
        .animation(.spring(duration: 0.2), value: hover)
        .help(link.url)
        .contextMenu {
            Button("Open") { open() }
            Button("Edit…") { editing = true }
            Button("Copy Link") { NSPasteboard.general.clearContents(); NSPasteboard.general.setString(link.url, forType: .string) }
            Divider()
            Button("Remove", role: .destructive) { store.data.quickLinks.removeAll { $0.id == link.id } }
        }
        .sheet(isPresented: $editing) { LinkEditor(link: link, isNew: false) { editing = false }.environment(\.theme, t) }
    }

    private func open() {
        var s = link.url.trimmingCharacters(in: .whitespaces)
        if !s.contains("://") { s = "https://" + s }
        if let u = URL(string: s) { NSWorkspace.shared.open(u) }
    }
}

// MARK: - Photo card

struct PhotoCardView: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t
    @State private var cropping: NSImage?

    var body: some View {
        @Bindable var store = store
        CardBox(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ZStack {
                    if let img = store.image(store.data.photo.file) {
                        Color.clear.aspectRatio(4.0 / 3.0, contentMode: .fit)
                            .overlay { Image(nsImage: img).resizable().scaledToFill() }
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    } else {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(t.subtle)
                            .aspectRatio(4.0 / 3.0, contentMode: .fit)
                            .overlay {
                                VStack(spacing: 8) {
                                    Image(systemName: "photo.on.rectangle.angled").font(.system(size: 26)).foregroundStyle(t.muted)
                                    Text("Add a photo that makes you smile").font(t.quote(13)).foregroundStyle(t.muted)
                                }
                            }
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture { if let img = ImagePicker.pick() { cropping = img } }
                .dropDestination(for: URL.self) { urls, _ in
                    if let u = urls.first, let img = NSImage(contentsOf: u) { cropping = img; return true }
                    return false
                }
                .contextMenu {
                    Button("Choose Photo…") { if let img = ImagePicker.pick() { cropping = img } }
                    if store.data.photo.file != nil {
                        Button("Remove Photo", role: .destructive) { store.deleteImage(store.data.photo.file); store.data.photo.file = nil }
                    }
                }
                TextField("Add a caption", text: $store.data.photo.caption)
                    .textFieldStyle(.plain)
                    .font(t.quote(13))
                    .foregroundStyle(t.muted)
                    .padding(.horizontal, 4)
            }
        }
        .sheet(item: Binding(get: { cropping.map(IdentifiedImage.init) }, set: { cropping = $0?.image })) { wrapped in
            CropSheet(image: wrapped.image, aspect: 4.0 / 3.0) { result in
                if let result, let name = store.saveImage(result) {
                    store.deleteImage(store.data.photo.file)
                    store.data.photo.file = name
                }
                cropping = nil
            }
            .environment(\.theme, t)
        }
    }
}

struct IdentifiedImage: Identifiable {
    let id = UUID()
    let image: NSImage
}

// MARK: - Focus mini card

struct FocusMiniCard: View {
    @Environment(FocusTimer.self) private var timer
    @Environment(Nav.self) private var nav
    @Environment(\.theme) private var t

    var body: some View {
        CardBox {
            VStack(alignment: .leading, spacing: 0) {
                CardHeader(title: "Focus") {
                    Text(timer.mode.rawValue).font(t.f(11, .medium)).foregroundStyle(t.muted)
                }
                HStack(spacing: 18) {
                    ZStack {
                        FocusRing(progress: timer.progress, lineWidth: 6)
                        Image(systemName: timer.mode == .focus ? "scope" : "cup.and.saucer").font(.system(size: 16)).foregroundStyle(t.accent)
                    }
                    .frame(width: 58, height: 58)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(timer.display).font(.system(size: 34, weight: .semibold, design: .rounded).monospacedDigit()).foregroundStyle(t.text)
                        Text("\(timer.todayMinutes) min focused today").font(t.f(11.5)).foregroundStyle(t.muted)
                    }
                    Spacer()
                    VStack(spacing: 6) {
                        PrimaryButton(title: timer.running ? "Pause" : "Start", symbol: timer.running ? "pause.fill" : "play.fill") { timer.toggle() }
                        LinkButton("Open timer") { nav.go(.working, work: .focus) }
                    }
                }
            }
        }
    }
}

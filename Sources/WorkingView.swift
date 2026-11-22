import SwiftUI
import AppKit

struct WorkingView: View {
    @Environment(Nav.self) private var nav
    @Environment(\.theme) private var t

    var body: some View {
        @Bindable var nav = nav
        VStack(alignment: .leading, spacing: 22) {
            PageHeader(title: "Working", subtitle: "Focus without the bloat.") {
                Segmented(options: WorkTab.allCases, selection: $nav.workTab) { $0.rawValue }
            }
            switch nav.workTab {
            case .tasks: TasksPanel()
            case .focus: ScrollView { FocusPanel() }.scrollIndicators(.never)
            case .habits: ScrollView { HabitsPanel() }.scrollIndicators(.never)
            }
        }
        .padding(.horizontal, 40)
        .padding(.top, 46)
        .padding(.bottom, 30)
        .frame(maxWidth: 1240, maxHeight: .infinity, alignment: .top)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Tasks

enum TaskScope: Hashable {
    case all, starred, upcoming, list(UUID)
}

struct TasksPanel: View {
    @Environment(Store.self) private var store
    @Environment(Nav.self) private var nav
    @Environment(\.theme) private var t
    @State private var scope: TaskScope = .all
    @State private var showCompleted = false
    @State private var newListName = ""
    @State private var addingList = false
    @State private var renaming: TaskList?

    var body: some View {
        HStack(alignment: .top, spacing: 22) {
            sidebar.frame(width: 230)
            CardBox(padding: 0) { taskArea }
                .frame(maxHeight: .infinity, alignment: .top)
        }
        .onAppear { if let id = nav.selectedListID { scope = .list(id) } }
        .onChange(of: scope) { _, s in if case .list(let id) = s { nav.selectedListID = id } else { nav.selectedListID = nil } }
        .sheet(item: $renaming) { list in ListEditor(list: list) { renaming = nil }.environment(\.theme, t) }
    }

    // MARK: Lists column

    private var sidebar: some View {
        CardBox(padding: 12) {
            VStack(alignment: .leading, spacing: 2) {
                SectionLabel("Today's Top 3").padding(.horizontal, 8).padding(.top, 6)
                TopThreeEditor().padding(.bottom, 10)

                SectionLabel("Views").padding(.horizontal, 8).padding(.bottom, 4)
                scopeRow(.all, "All tasks", "tray", nil, count: store.data.tasks.filter { !$0.done }.count)
                scopeRow(.starred, "Starred", "star", nil, count: store.data.tasks.filter { !$0.done && $0.starred }.count)
                scopeRow(.upcoming, "Upcoming", "calendar", nil, count: store.data.tasks.filter { !$0.done && $0.due != nil }.count)

                SectionLabel("Lists").padding(.horizontal, 8).padding(.top, 14).padding(.bottom, 4)
                ForEach(store.data.taskLists) { list in
                    scopeRow(.list(list.id), list.name, nil, Color(hex: list.colorHex),
                             count: store.data.tasks.filter { !$0.done && $0.listID == list.id }.count)
                        .contextMenu {
                            Button("Edit List…") { renaming = list }
                            Divider()
                            Button("Delete List", role: .destructive) { deleteList(list) }
                                .disabled(store.data.taskLists.count <= 1)
                        }
                }
                if addingList {
                    TextField("List name", text: $newListName)
                        .textFieldStyle(.plain).font(t.f(13))
                        .padding(.horizontal, 10).padding(.vertical, 7)
                        .background(RoundedRectangle(cornerRadius: 8).fill(t.subtle))
                        .onSubmit {
                            let n = newListName.trimmingCharacters(in: .whitespaces)
                            if !n.isEmpty {
                                let l = TaskList(name: n, colorHex: Swatches.lists[store.data.taskLists.count % Swatches.lists.count])
                                store.data.taskLists.append(l)
                                scope = .list(l.id)
                            }
                            newListName = ""; addingList = false
                        }
                        .onExitCommand { addingList = false; newListName = "" }
                } else {
                    Button { addingList = true } label: {
                        Label("New list", systemImage: "plus").font(t.f(12.5)).foregroundStyle(t.muted)
                            .padding(.horizontal, 10).padding(.vertical, 7)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func scopeRow(_ s: TaskScope, _ title: String, _ symbol: String?, _ color: Color?, count: Int) -> some View {
        let on = scope == s
        return Button { scope = s } label: {
            HStack(spacing: 9) {
                if let symbol {
                    Image(systemName: symbol).font(.system(size: 12)).frame(width: 16).foregroundStyle(on ? t.accent : t.muted)
                } else if let color {
                    RoundedRectangle(cornerRadius: 4, style: .continuous).fill(color).frame(width: 12, height: 12).frame(width: 16)
                }
                Text(title).font(t.f(13, on ? .semibold : .regular)).foregroundStyle(t.text).lineLimit(1)
                Spacer()
                if count > 0 { Text("\(count)").font(t.f(11.5)).foregroundStyle(t.muted) }
            }
            .padding(.horizontal, 10).padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(on ? t.accent.opacity(0.12) : .clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func deleteList(_ list: TaskList) {
        guard store.data.taskLists.count > 1 else { return }
        store.data.tasks.removeAll { $0.listID == list.id }
        store.data.taskLists.removeAll { $0.id == list.id }
        if scope == .list(list.id) { scope = .all }
    }

    // MARK: Task area

    private var currentList: TaskList? {
        if case .list(let id) = scope { return store.list(id) }
        return nil
    }

    private var scopeTitle: String {
        switch scope {
        case .all: return "All tasks"
        case .starred: return "Starred"
        case .upcoming: return "Upcoming"
        case .list: return currentList?.name ?? "List"
        }
    }

    private func inScope(_ task: TaskItem) -> Bool {
        switch scope {
        case .all: return true
        case .starred: return task.starred
        case .upcoming: return task.due != nil
        case .list(let id): return task.listID == id
        }
    }

    private var openTasks: [TaskItem] {
        let base = store.data.tasks.filter { !$0.done && inScope($0) }
        if scope == .upcoming { return base.sorted { ($0.due ?? .distantFuture) < ($1.due ?? .distantFuture) } }
        return base.sorted { $0.order < $1.order }
    }

    private var doneTasks: [TaskItem] {
        store.data.tasks.filter { $0.done && inScope($0) }.sorted { ($0.completedAt ?? .distantPast) > ($1.completedAt ?? .distantPast) }
    }

    private var taskArea: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                if let l = currentList {
                    RoundedRectangle(cornerRadius: 5, style: .continuous).fill(Color(hex: l.colorHex)).frame(width: 14, height: 14)
                }
                Text(scopeTitle).font(t.f(20, .bold)).foregroundStyle(t.text)
                Text("\(openTasks.count) open").font(t.f(12)).foregroundStyle(t.muted)
                Spacer()
                if let l = currentList {
                    IconButton(symbol: "slider.horizontal.3", size: 12, help: "Edit list") { renaming = l }
                }
            }
            .padding(.horizontal, 22).padding(.top, 20).padding(.bottom, 12)

            AddField(placeholder: "Add a task to \(currentList?.name ?? (store.data.taskLists.first?.name ?? "your list"))…  (Return)") { title in
                store.addTask(title, list: currentList?.id, starred: scope == .starred,
                              due: scope == .upcoming ? Calendar.current.startOfDay(for: Date()) : nil)
            }
            .padding(.horizontal, 12).padding(.bottom, 6)

            List {
                ForEach(openTasks) { task in
                    TaskRow(task: task, showList: currentList == nil)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 0, leading: 4, bottom: 0, trailing: 4))
                }
                .onMove(perform: move)

                if openTasks.isEmpty {
                    EmptyHint(text: "Nothing here. A clear plate is a good plate.")
                        .listRowSeparator(.hidden).listRowBackground(Color.clear)
                }

                if !doneTasks.isEmpty {
                    HStack {
                        Button { withAnimation { showCompleted.toggle() } } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "chevron.right").font(.system(size: 9, weight: .bold))
                                    .rotationEffect(.degrees(showCompleted ? 90 : 0))
                                Text("Completed (\(doneTasks.count))").font(t.f(12, .medium))
                            }
                            .foregroundStyle(t.muted)
                        }
                        .buttonStyle(.plain)
                        Spacer()
                        if showCompleted {
                            Button("Clear completed") {
                                let ids = Set(doneTasks.map(\.id))
                                withAnimation { store.data.tasks.removeAll { ids.contains($0.id) } }
                            }
                            .buttonStyle(.plain).font(t.f(11.5)).foregroundStyle(t.accent)
                        }
                    }
                    .padding(.top, 12).padding(.horizontal, 8)
                    .listRowSeparator(.hidden).listRowBackground(Color.clear)

                    if showCompleted {
                        ForEach(doneTasks) { task in
                            TaskRow(task: task, showList: currentList == nil)
                                .listRowSeparator(.hidden).listRowBackground(Color.clear)
                                .listRowInsets(EdgeInsets(top: 0, leading: 4, bottom: 0, trailing: 4))
                        }
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .padding(.horizontal, 8)
            .padding(.bottom, 10)
        }
    }

    private func move(from source: IndexSet, to dest: Int) {
        var ordered = openTasks
        ordered.move(fromOffsets: source, toOffset: dest)
        // Re-number only the visible tasks, keeping them within their original order slots.
        let slots = openTasks.map(\.order).sorted()
        for (i, task) in ordered.enumerated() {
            if let idx = store.data.tasks.firstIndex(where: { $0.id == task.id }) { store.data.tasks[idx].order = slots[i] }
        }
    }
}

struct TaskRow: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t
    let task: TaskItem
    var showList: Bool
    @State private var hover = false
    @State private var title = ""
    @State private var showDue = false
    @State private var showNotes = false
    @FocusState private var editing: Bool

    private var index: Int? { store.data.tasks.firstIndex { $0.id == task.id } }

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            CheckSquare(done: task.done) { store.toggleTask(task.id) }
            if showList { ListBadge(list: store.list(task.listID)) }
            VStack(alignment: .leading, spacing: 2) {
                TextField("Task", text: $title)
                    .textFieldStyle(.plain)
                    .font(t.f(13.5))
                    .strikethrough(task.done, color: t.muted)
                    .foregroundStyle(task.done ? t.muted : t.text)
                    .focused($editing)
                    .onSubmit { commit() }
                    .onChange(of: editing) { _, e in if !e { commit() } }
                if !task.notes.isEmpty {
                    Text(task.notes).font(t.f(11.5)).foregroundStyle(t.muted).lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            if let due = task.due { DuePill(date: due).onTapGesture { showDue = true } }
            HStack(spacing: 0) {
                IconButton(symbol: "calendar", size: 11, help: "Due date") { showDue = true }
                    .popover(isPresented: $showDue) { DuePopover(task: task) { showDue = false }.environment(\.theme, t) }
                IconButton(symbol: "text.alignleft", size: 11, help: "Notes") { showNotes = true }
                    .popover(isPresented: $showNotes) { TaskNotesPopover(task: task).environment(\.theme, t) }
                Menu {
                    ForEach(store.data.taskLists) { l in
                        Button { if let i = index { store.data.tasks[i].listID = l.id } } label: {
                            Label(l.name, systemImage: task.listID == l.id ? "checkmark" : "circle.fill")
                        }
                    }
                } label: { Image(systemName: "folder").font(.system(size: 11)).foregroundStyle(t.muted) }
                    .menuStyle(.borderlessButton).menuIndicator(.hidden).frame(width: 26).help("Move to list")
                IconButton(symbol: "trash", size: 11, help: "Delete") { withAnimation { store.data.tasks.removeAll { $0.id == task.id } } }
            }
            .opacity(hover ? 1 : 0)
            Button { if let i = index { store.data.tasks[i].starred.toggle() } } label: {
                Image(systemName: task.starred ? "star.fill" : "star")
                    .font(.system(size: 12))
                    .foregroundStyle(task.starred ? t.accent : t.muted.opacity(hover ? 0.8 : 0.0))
                    .frame(width: 22, height: 22)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(task.starred ? "Unstar" : "Star")
        }
        .padding(.vertical, 6).padding(.horizontal, 10)
        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(hover ? t.subtle : .clear))
        .onHover { hover = $0 }
        .onAppear { title = task.title }
        .onChange(of: task.title) { _, v in if !editing { title = v } }
        .contextMenu {
            Button(task.starred ? "Unstar" : "Star") { if let i = index { store.data.tasks[i].starred.toggle() } }
            Button("Add to Today's Top 3") { store.addTopThree(task.title) }.disabled(store.data.topThree.count >= 3)
            Button("Focus on this") {
                FocusTimer.shared.label = task.title
                Nav.shared.go(.working, work: .focus)
            }
            Divider()
            Button("Delete", role: .destructive) { store.data.tasks.removeAll { $0.id == task.id } }
        }
    }

    private func commit() {
        let v = title.trimmingCharacters(in: .whitespaces)
        guard let i = index else { return }
        if v.isEmpty { title = task.title; return }
        if store.data.tasks[i].title != v { store.data.tasks[i].title = v }
    }
}

struct DuePopover: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t
    let task: TaskItem
    var onClose: () -> Void
    @State private var date = Date()

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                quick("Today", 0); quick("Tomorrow", 1); quick("Next week", 7)
            }
            DatePicker("", selection: $date, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .labelsHidden()
                .onChange(of: date) { _, d in set(d) }
            HStack {
                if task.due != nil { SoftButton(title: "Clear", symbol: "xmark") { set(nil) } }
                Spacer()
                PrimaryButton(title: "Done") { onClose() }
            }
        }
        .padding(14)
        .onAppear { date = task.due ?? Date() }
    }

    private func quick(_ label: String, _ days: Int) -> some View {
        Chip(title: label, selected: false) {
            set(Calendar.current.date(byAdding: .day, value: days, to: Calendar.current.startOfDay(for: Date())))
            onClose()
        }
    }

    private func set(_ d: Date?) {
        if let i = store.data.tasks.firstIndex(where: { $0.id == task.id }) { store.data.tasks[i].due = d.map { Calendar.current.startOfDay(for: $0) } }
    }
}

struct TaskNotesPopover: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t
    let task: TaskItem
    @State private var text = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            FieldLabel("Notes")
            TextEditor(text: $text)
                .font(t.f(13))
                .scrollContentBackground(.hidden)
                .frame(width: 280, height: 120)
                .padding(6)
                .background(RoundedRectangle(cornerRadius: 8).fill(t.bg))
        }
        .padding(14)
        .onAppear { text = task.notes }
        .onChange(of: text) { _, v in
            if let i = store.data.tasks.firstIndex(where: { $0.id == task.id }) { store.data.tasks[i].notes = v }
        }
    }
}

struct ListEditor: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t
    @State var list: TaskList
    var onClose: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Edit list").font(t.f(16, .bold)).foregroundStyle(t.text)
            ThemedTextField(placeholder: "Name", text: $list.name)
            FieldLabel("Colour")
            HStack(spacing: 8) {
                ForEach(Swatches.lists, id: \.self) { hex in
                    Circle().fill(Color(hex: hex)).frame(width: 22, height: 22)
                        .overlay(Circle().strokeBorder(t.text, lineWidth: list.colorHex == hex ? 2 : 0).padding(-3))
                        .onTapGesture { list.colorHex = hex }
                }
            }
            HStack {
                Spacer()
                SoftButton(title: "Cancel") { onClose() }.keyboardShortcut(.cancelAction)
                PrimaryButton(title: "Save") {
                    if let i = store.data.taskLists.firstIndex(where: { $0.id == list.id }), !list.name.trimmingCharacters(in: .whitespaces).isEmpty {
                        store.data.taskLists[i] = list
                    }
                    onClose()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20).frame(width: 340).background(t.surface)
    }
}

/// Compact Top 3 editor for the Working sidebar.
struct TopThreeEditor: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(store.data.topThree.enumerated()), id: \.element.id) { idx, item in
                HoverRow { hover in
                    HStack(spacing: 8) {
                        Text("\(idx + 1)").font(t.f(11, .bold)).foregroundStyle(t.accent).frame(width: 10)
                        CheckCircle(done: item.done, size: 14) {
                            if let i = store.data.topThree.firstIndex(where: { $0.id == item.id }) { store.data.topThree[i].done.toggle() }
                        }
                        Text(item.title).font(t.f(12.5)).strikethrough(item.done, color: t.muted)
                            .foregroundStyle(item.done ? t.muted : t.text).lineLimit(1)
                        Spacer()
                        if hover {
                            Button { store.data.topThree.removeAll { $0.id == item.id } } label: {
                                Image(systemName: "xmark").font(.system(size: 8.5, weight: .bold)).foregroundStyle(t.muted)
                            }.buttonStyle(.plain)
                        }
                    }
                }
            }
            if store.data.topThree.count < 3 {
                AddField(placeholder: "Add (\(3 - store.data.topThree.count) left)") { store.addTopThree($0) }
            }
        }
    }
}

// MARK: - Focus

struct FocusPanel: View {
    @Environment(Store.self) private var store
    @Environment(FocusTimer.self) private var timer
    @Environment(\.theme) private var t

    var body: some View {
        @Bindable var timer = timer
        @Bindable var store = store
        HStack(alignment: .top, spacing: 22) {
            CardBox(padding: 30) {
                VStack(spacing: 24) {
                    Segmented(options: FocusTimer.Mode.allCases, selection: Binding(get: { timer.mode }, set: { timer.setMode($0) })) { $0.rawValue }
                    ZStack {
                        FocusRing(progress: timer.progress, lineWidth: 12)
                        VStack(spacing: 6) {
                            Text(timer.display)
                                .font(.system(size: 64, weight: .semibold, design: .rounded).monospacedDigit())
                                .foregroundStyle(t.text)
                                .contentTransition(.numericText())
                            Text(timer.running ? (timer.mode == .focus ? "Focusing" : "On a break") : "Paused")
                                .font(t.f(13)).foregroundStyle(t.muted)
                        }
                    }
                    .frame(width: 280, height: 280)

                    TextField("What are you focusing on?", text: $timer.label)
                        .textFieldStyle(.plain)
                        .multilineTextAlignment(.center)
                        .font(t.quote(15))
                        .foregroundStyle(t.text)
                        .frame(maxWidth: 360)
                        .padding(.vertical, 8)
                        .overlay(alignment: .bottom) { Rectangle().fill(t.border).frame(height: 1) }

                    HStack(spacing: 14) {
                        IconButton(symbol: "arrow.counterclockwise", size: 15, help: "Reset") { timer.reset() }
                        Button { timer.toggle() } label: {
                            Image(systemName: timer.running ? "pause.fill" : "play.fill")
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundStyle(t.isDark ? .black.opacity(0.85) : .white)
                                .frame(width: 66, height: 66)
                                .background(Circle().fill(t.accent))
                                .shadow(color: t.accent.opacity(0.35), radius: 10, y: 4)
                        }
                        .buttonStyle(.plain)
                        .keyboardShortcut(.space, modifiers: [])
                        IconButton(symbol: "forward.end", size: 15, help: "Skip to next") { timer.skip() }
                    }

                    HStack(spacing: 6) {
                        let every = max(1, store.data.settings.focus.longEvery)
                        ForEach(0..<every, id: \.self) { i in
                            Circle().fill(i < timer.completedFocusRounds % every ? t.accent : t.subtle.opacity(2.5)).frame(width: 8, height: 8)
                        }
                    }
                    .help("Rounds until a long break")
                }
                .frame(maxWidth: .infinity)
            }

            VStack(spacing: 22) {
                CardBox {
                    VStack(alignment: .leading, spacing: 12) {
                        CardHeader("Durations")
                        stepper("Focus", $store.data.settings.focus.focusMinutes, 5...120, step: 5)
                        stepper("Short break", $store.data.settings.focus.shortBreak, 1...30, step: 1)
                        stepper("Long break", $store.data.settings.focus.longBreak, 5...60, step: 5)
                        stepper("Long break every", $store.data.settings.focus.longEvery, 2...8, step: 1, unit: "rounds")
                        Toggle("Start breaks automatically", isOn: $store.data.settings.focus.autoStartBreaks).toggleStyle(.switch).controlSize(.small).font(t.f(12.5))
                        Toggle("Play a sound when time's up", isOn: $store.data.settings.focus.sound).toggleStyle(.switch).controlSize(.small).font(t.f(12.5))
                    }
                }
                CardBox {
                    VStack(alignment: .leading, spacing: 8) {
                        CardHeader("Today")
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text("\(timer.todayMinutes)").font(t.f(30, .bold)).foregroundStyle(t.text)
                            Text("minutes of focus").font(t.f(13)).foregroundStyle(t.muted)
                        }
                        let recent = store.data.focusLog.filter { Calendar.current.isDateInToday($0.start) }.reversed()
                        if recent.isEmpty { EmptyHint(text: "No sessions yet today. No pressure.") }
                        ForEach(Array(recent.prefix(6))) { s in
                            HStack {
                                Text(Day.format(s.start, "jmm")).font(t.f(11.5).monospacedDigit()).foregroundStyle(t.muted).frame(width: 60, alignment: .leading)
                                Text(s.label.isEmpty ? "Focus" : s.label).font(t.f(12.5)).foregroundStyle(t.text).lineLimit(1)
                                Spacer()
                                Text("\(s.minutes)m").font(t.f(11.5)).foregroundStyle(t.muted)
                            }
                        }
                    }
                }
            }
            .frame(width: 330)
        }
        .onChange(of: store.data.settings.focus) { _, _ in timer.refreshIfIdle() }
    }

    private func stepper(_ label: String, _ value: Binding<Int>, _ range: ClosedRange<Int>, step: Int, unit: String = "min") -> some View {
        HStack {
            Text(label).font(t.f(12.5)).foregroundStyle(t.text)
            Spacer()
            Text("\(value.wrappedValue) \(unit)").font(t.f(12.5).monospacedDigit()).foregroundStyle(t.muted)
            Stepper("", value: value, in: range, step: step).labelsHidden()
        }
    }
}

// MARK: - Habits

struct HabitsPanel: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t
    @State private var newName = ""
    @State private var newEmoji = "🌱"
    @State private var showArchived = false
    @State private var editing: Habit?

    private let days = Day.lastDays(7)

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            CardBox {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        SectionLabel("Daily habits")
                        Spacer()
                        HStack(spacing: 0) {
                            ForEach(days, id: \.self) { d in
                                VStack(spacing: 1) {
                                    Text(Day.format(d, "EEEEE")).font(t.f(10, .semibold))
                                    Text(Day.format(d, "d")).font(t.f(10))
                                }
                                .foregroundStyle(Calendar.current.isDateInToday(d) ? t.accent : t.muted)
                                .frame(width: 34)
                            }
                        }
                        Color.clear.frame(width: 90)
                    }
                    .padding(.bottom, 10)

                    let habits = store.data.habits.filter { !$0.archived }
                    if habits.isEmpty { EmptyHint(text: "Start with one tiny habit. You can always add more.") }
                    ForEach(habits) { h in habitRow(h) }

                    HStack(spacing: 10) {
                        EmojiField(emoji: $newEmoji, size: 15)
                        TextField("New habit, e.g. Stretch for 5 minutes", text: $newName)
                            .textFieldStyle(.plain).font(t.f(13))
                            .onSubmit(add)
                        PrimaryButton(title: "Add", symbol: "plus", action: add)
                    }
                    .padding(.top, 14)
                }
            }

            let archived = store.data.habits.filter(\.archived)
            if !archived.isEmpty {
                CardBox {
                    VStack(alignment: .leading, spacing: 8) {
                        Button { withAnimation { showArchived.toggle() } } label: {
                            HStack {
                                SectionLabel("Resting habits (\(archived.count))", color: t.muted)
                                Image(systemName: "chevron.right").font(.system(size: 9, weight: .bold)).foregroundStyle(t.muted)
                                    .rotationEffect(.degrees(showArchived ? 90 : 0))
                            }
                        }.buttonStyle(.plain)
                        if showArchived {
                            ForEach(archived) { h in
                                HStack {
                                    Text("\(h.emoji)  \(h.name)").font(t.f(13)).foregroundStyle(t.muted)
                                    Spacer()
                                    LinkButton("Bring back") { setArchived(h, false) }
                                    IconButton(symbol: "trash", size: 11, help: "Delete for good") { store.data.habits.removeAll { $0.id == h.id } }
                                }
                            }
                        }
                    }
                }
            }

            Text("No streaks, no guilt. Missed a day? That's just a day.").font(t.quote(13)).foregroundStyle(t.muted)
        }
        .sheet(item: $editing) { h in HabitEditor(habit: h) { editing = nil }.environment(\.theme, t) }
    }

    private func habitRow(_ h: Habit) -> some View {
        HoverRow { hover in
            HStack(spacing: 10) {
                Text(h.emoji).font(.system(size: 16)).frame(width: 24)
                Text(h.name).font(t.f(13.5)).foregroundStyle(t.text).lineLimit(1)
                Spacer()
                HStack(spacing: 0) {
                    ForEach(days, id: \.self) { d in
                        let done = h.isDone(d)
                        Button { store.toggleHabit(h.id, on: d) } label: {
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(done ? t.accent : t.subtle.opacity(1.6))
                                .overlay { if done { Image(systemName: "checkmark").font(.system(size: 9, weight: .bold)).foregroundStyle(.white) } }
                                .frame(width: 22, height: 22)
                                .frame(width: 34)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .help(Day.format(d, "EEEEdMMMM"))
                    }
                }
                HStack(spacing: 0) {
                    let week = days.filter { h.isDone($0) }.count
                    Text("\(week)/7").font(t.f(11.5).monospacedDigit()).foregroundStyle(t.muted).frame(width: 34)
                    Menu {
                        Button("Edit…") { editing = h }
                        Button("Move Up") { move(h, -1) }
                        Button("Move Down") { move(h, 1) }
                        Divider()
                        Button("Rest this habit") { setArchived(h, true) }
                        Button("Delete", role: .destructive) { store.data.habits.removeAll { $0.id == h.id } }
                    } label: { Image(systemName: "ellipsis").font(.system(size: 12)).foregroundStyle(t.muted) }
                        .menuStyle(.borderlessButton).menuIndicator(.hidden).frame(width: 40)
                        .opacity(hover ? 1 : 0.3)
                }
                .frame(width: 90)
            }
        }
        .padding(.horizontal, -8)
    }

    private func add() {
        let n = newName.trimmingCharacters(in: .whitespaces)
        guard !n.isEmpty else { return }
        store.data.habits.append(Habit(name: n, emoji: newEmoji.isEmpty ? "🌱" : newEmoji))
        newName = ""
    }

    private func setArchived(_ h: Habit, _ v: Bool) {
        if let i = store.data.habits.firstIndex(where: { $0.id == h.id }) { store.data.habits[i].archived = v }
    }

    private func move(_ h: Habit, _ delta: Int) {
        guard let i = store.data.habits.firstIndex(where: { $0.id == h.id }) else { return }
        let j = i + delta
        guard j >= 0, j < store.data.habits.count else { return }
        store.data.habits.swapAt(i, j)
    }
}

struct HabitEditor: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t
    @State var habit: Habit
    var onClose: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Edit habit").font(t.f(16, .bold)).foregroundStyle(t.text)
            HStack(spacing: 10) {
                EmojiField(emoji: $habit.emoji)
                ThemedTextField(placeholder: "Habit", text: $habit.name)
            }
            HStack {
                Spacer()
                SoftButton(title: "Cancel") { onClose() }.keyboardShortcut(.cancelAction)
                PrimaryButton(title: "Save") {
                    if let i = store.data.habits.firstIndex(where: { $0.id == habit.id }) { store.data.habits[i] = habit }
                    onClose()
                }.keyboardShortcut(.defaultAction)
            }
        }
        .padding(20).frame(width: 340).background(t.surface)
    }
}

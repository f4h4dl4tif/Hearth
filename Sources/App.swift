import SwiftUI
import AppKit

@main
struct HearthApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var store = Store.shared
    @State private var nav = Nav.shared
    @State private var focus = FocusTimer.shared

    var body: some Scene {
        WindowGroup("Hearth", id: "main") {
            RootView()
                .environment(store)
                .environment(nav)
                .environment(focus)
                .frame(minWidth: 980, minHeight: 660)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1320, height: 900)
        .commands {
            CommandGroup(replacing: .newItem) {}
            CommandGroup(replacing: .appSettings) {
                Button("Settings…") { nav.go(.settings) }.keyboardShortcut(",")
            }
            CommandMenu("Go") {
                Button("Home") { nav.go(.home) }.keyboardShortcut("1")
                Button("Checking In") { nav.go(.journal) }.keyboardShortcut("2")
                Button("Working") { nav.go(.working) }.keyboardShortcut("3")
                Button("Consuming") { nav.go(.consuming) }.keyboardShortcut("4")
                Divider()
                Button("Focus Timer") { nav.go(.working, work: .focus) }.keyboardShortcut("f", modifiers: [.command, .shift])
                Button("Start / Pause Focus") { focus.toggle() }.keyboardShortcut("p", modifiers: [.command, .shift])
            }
            CommandMenu("View") {
                Button("Toggle Light / Dark") { toggleDark() }.keyboardShortcut("d", modifiers: [.command, .shift])
            }
        }
    }

    private func toggleDark() {
        let isDark = store.data.settings.appearance == .dark ||
            (store.data.settings.appearance == .system && NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua)
        store.data.settings.appearance = isDark ? .light : .dark
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
    func applicationWillTerminate(_ notification: Notification) { Store.shared.saveNow() }
    func applicationDidBecomeActive(_ notification: Notification) { Store.shared.rollOverDay() }
    func applicationDidResignActive(_ notification: Notification) { Store.shared.saveNow() }

    /// Development aid: HEARTH_SNAPSHOT=/path.png writes the main window to a PNG and quits.
    func applicationDidFinishLaunching(_ notification: Notification) {
        #if DEBUG
        if let dir = GlassSnapshot.outputDir {
            DispatchQueue.main.async { GlassSnapshot.run(to: dir) }
            return
        }
        #endif
        guard let path = ProcessInfo.processInfo.environment["HEARTH_SNAPSHOT"] else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            guard let win = NSApp.windows.first(where: { $0.isVisible && $0.contentView != nil }),
                  let view = win.contentView?.superview ?? win.contentView,
                  let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { exit(1) }
            view.cacheDisplay(in: view.bounds, to: rep)
            try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
            exit(0)
        }
    }
}

struct RootView: View {
    @Environment(Store.self) private var store
    @Environment(Nav.self) private var nav
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let isDark = store.data.settings.appearance == .dark || (store.data.settings.appearance == .system && scheme == .dark)
        let theme = store.theme(dark: isDark)
        HStack(spacing: 0) {
            Sidebar()
            ZStack {
                if theme.glass { Color.clear } else { theme.bg }
                Group {
                    switch nav.page {
                    case .home: HomeView()
                    case .journal: JournalView()
                    case .working: WorkingView()
                    case .consuming: ConsumingView()
                    case .settings: SettingsView()
                    }
                }
                .transition(.opacity)
            }
        }
        .background { if theme.glass { HearthBackdrop() } }
        .ignoresSafeArea()
        .environment(\.theme, theme)
        .tint(theme.accent)
        .foregroundStyle(theme.text)
        .preferredColorScheme(store.data.settings.appearance.scheme)
        .animation(.easeInOut(duration: 0.25), value: store.data.settings.paletteID)
        .sheet(isPresented: Binding(get: { !store.data.settings.onboarded }, set: { _ in })) {
            WelcomeView().environment(\.theme, theme).interactiveDismissDisabled()
        }
    }
}

struct Sidebar: View {
    @Environment(Store.self) private var store
    @Environment(Nav.self) private var nav
    @Environment(FocusTimer.self) private var focus
    @Environment(\.theme) private var t

    var body: some View {
        VStack(spacing: 6) {
            HearthLogo(size: 30, accent: t.accent)
                .padding(.top, t.glass ? 16 : 44)
                .padding(.bottom, 18)
                .onTapGesture { nav.go(.home) }
            item(.home)
            item(.journal)
            item(.working)
            item(.consuming)
            Spacer()
            if focus.running {
                Button { nav.go(.working, work: .focus) } label: {
                    VStack(spacing: 3) {
                        ZStack {
                            FocusRing(progress: focus.progress, lineWidth: 2.5).frame(width: 26, height: 26)
                            Image(systemName: "scope").font(.system(size: 10)).foregroundStyle(t.railIcon)
                        }
                        Text(focus.display).font(.system(size: 9, weight: .semibold).monospacedDigit()).foregroundStyle(t.railIcon)
                    }
                }
                .buttonStyle(.plain)
                .help("Focus timer")
                .padding(.bottom, 8)
            }
            SidebarButton(symbol: t.isDark ? "sun.max" : "moon", selected: false, help: t.isDark ? "Light mode" : "Dark mode") {
                withAnimation(.easeInOut(duration: 0.3)) { store.data.settings.appearance = t.isDark ? .light : .dark }
            }
            item(.settings)
                .padding(.bottom, 16)
        }
        .frame(width: 68)
        .frame(maxHeight: .infinity)
        .modifier(SidebarSurface())
    }

    private func item(_ p: Page) -> some View {
        SidebarButton(symbol: p.symbol, selected: nav.page == p, help: p.title) { nav.go(p) }
    }
}

struct SidebarButton: View {
    @Environment(\.theme) private var t
    let symbol: String
    let selected: Bool
    let help: String
    var action: () -> Void
    @State private var hover = false

    var body: some View {
        Button(action: action) {
            Image(systemName: selected ? filled(symbol) : symbol)
                .font(.system(size: 15, weight: .regular))
                .foregroundStyle(selected ? t.accent : t.railIcon.opacity(hover ? 1 : 0.8))
                .frame(width: 40, height: 38)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(selected ? t.railHighlight : (hover ? t.railHover : .clear)))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
        .help(help)
    }

    private func filled(_ s: String) -> String {
        switch s {
        case "house", "heart", "book.closed", "gearshape": return s + ".fill"
        default: return s
        }
    }
}

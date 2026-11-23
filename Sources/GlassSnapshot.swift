#if DEBUG
import SwiftUI
import AppKit

/// Developer aid: `Hearth --glass-snapshot <dir>` (with HEARTH_DATA_DIR + HEARTH_DEMO=1) captures every page with the
/// Liquid Glass theme off and on, light and dark, via a real on-screen window capture, then quits.
enum GlassSnapshot {
    static var outputDir: String? {
        guard let i = CommandLine.arguments.firstIndex(of: "--glass-snapshot"), i + 1 < CommandLine.arguments.count else { return nil }
        return CommandLine.arguments[i + 1]
    }

    static func run(to dir: String) {
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        let store = Store.shared, nav = Nav.shared
        let saved = (store.data.settings.glass, store.data.settings.appearance)
        func wait(_ s: Double) { RunLoop.main.run(until: Date().addingTimeInterval(s)) }
        wait(1.5)
        guard let window = NSApp.windows.first(where: { $0.isVisible && $0.contentView != nil }) else { exit(2) }
        window.setContentSize(NSSize(width: 1320, height: 900))
        window.center()
        let pages: [(String, () -> Void)] = [
            ("home", { nav.page = .home }),
            ("journal", { nav.page = .journal }),
            ("tasks", { nav.page = .working; nav.workTab = .tasks }),
            ("focus", { nav.page = .working; nav.workTab = .focus }),
            ("habits", { nav.page = .working; nav.workTab = .habits }),
            ("consuming", { nav.page = .consuming }),
            ("settings", { nav.page = .settings }),
        ]
        for dark in [false, true] {
            store.data.settings.appearance = dark ? .dark : .light
            for glass in [false, true] {
                store.data.settings.glass = glass
                let tag = "\(glass ? "glass" : "plain")-\(dark ? "dark" : "light")"
                for (name, go) in pages {
                    go(); wait(1.3)
                    capture(window, "\(dir)/\(name)-\(tag).png")
                }
            }
        }
        store.data.settings.glass = saved.0
        store.data.settings.appearance = saved.1
        store.saveNow()
        exit(0)
    }

    private typealias CapFn = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?

    static func capture(_ window: NSWindow, _ path: String) {
        guard let sym = dlsym(dlopen(nil, RTLD_NOW), "CGWindowListCreateImage") else { return }
        let f = unsafeBitCast(sym, to: CapFn.self)
        guard let img = f(.null, 8, UInt32(window.windowNumber), 1 | 8)?.takeRetainedValue(),
              let png = NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:]) else { return }
        try? png.write(to: URL(fileURLWithPath: path))
    }
}
#endif

import Foundation
import SwiftUI
import AppKit
import UniformTypeIdentifiers

/// Local-first store. Everything lives in one JSON file plus an images folder in
/// ~/Library/Application Support/Hearth. Nothing ever leaves the machine.
@Observable final class Store {
    static let shared = Store()

    var data: DashboardData { didSet { scheduleSave() } }

    @ObservationIgnored let folder: URL
    @ObservationIgnored let fileURL: URL
    @ObservationIgnored let imagesFolder: URL
    @ObservationIgnored private var saveWork: DispatchWorkItem?
    @ObservationIgnored private let imageCache = NSCache<NSString, NSImage>()
    @ObservationIgnored var lastLoadError: String?

    init() {
        let env = ProcessInfo.processInfo.environment
        if let custom = env["HEARTH_DATA_DIR"], !custom.isEmpty {
            folder = URL(fileURLWithPath: custom, isDirectory: true)   // for testing without touching real data
        } else {
            let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            folder = base.appendingPathComponent("Hearth", isDirectory: true)
        }
        fileURL = folder.appendingPathComponent("dashboard-data.json")
        imagesFolder = folder.appendingPathComponent("images", isDirectory: true)
        try? FileManager.default.createDirectory(at: imagesFolder, withIntermediateDirectories: true)
        data = DashboardData()
        if let loaded = Store.load(from: fileURL) {
            data = loaded
        } else if FileManager.default.fileExists(atPath: fileURL.path) {
            // Keep a copy of a file we could not read rather than overwrite it.
            let backup = folder.appendingPathComponent("dashboard-data.unreadable-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.copyItem(at: fileURL, to: backup)
            lastLoadError = "Your data file could not be read. A copy was kept at \(backup.lastPathComponent)."
        }
        if env["HEARTH_DEMO"] == "1" && !data.settings.onboarded {
            Library.seed(into: &data)
            data.settings.name = "Sam"
            data.settings.onboarded = true
        }
        if let p = env["HEARTH_PALETTE"] { data.settings.paletteID = p }
        if let m = env["HEARTH_APPEARANCE"], let mode = AppearanceMode(rawValue: m) { data.settings.appearance = mode }
        rollOverDay()
    }

    // MARK: Persistence

    private static func load(from url: URL) -> DashboardData? {
        guard let raw = try? Data(contentsOf: url) else { return nil }
        return decodeTolerant(raw)
    }

    /// Fills any keys missing from older files with today's defaults, then decodes.
    static func decodeTolerant(_ raw: Data) -> DashboardData? {
        let dec = JSONDecoder(); dec.dateDecodingStrategy = .iso8601
        if let d = try? dec.decode(DashboardData.self, from: raw) { return d }
        let enc = JSONEncoder(); enc.dateEncodingStrategy = .iso8601
        guard let defaults = try? enc.encode(DashboardData()),
              let defObj = try? JSONSerialization.jsonObject(with: defaults) as? [String: Any],
              let loadedObj = try? JSONSerialization.jsonObject(with: raw) as? [String: Any] else { return nil }
        let merged = merge(defObj, loadedObj)
        guard let mergedData = try? JSONSerialization.data(withJSONObject: merged) else { return nil }
        return try? dec.decode(DashboardData.self, from: mergedData)
    }

    private static func merge(_ base: [String: Any], _ over: [String: Any]) -> [String: Any] {
        var out = base
        for (k, v) in over {
            if let b = base[k] as? [String: Any], let o = v as? [String: Any] { out[k] = merge(b, o) } else { out[k] = v }
        }
        return out
    }

    func encoded(pretty: Bool = true) -> Data? {
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        if pretty { enc.outputFormatting = [.prettyPrinted, .sortedKeys] }
        return try? enc.encode(data)
    }

    private func scheduleSave() {
        saveWork?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.saveNow() }
        saveWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: work)
    }

    func saveNow() {
        saveWork?.cancel()
        guard let bytes = encoded() else { return }
        try? bytes.write(to: fileURL, options: .atomic)
    }

    /// New day: clear finished Top 3 items so the row starts fresh.
    func rollOverDay() {
        let today = Day.key()
        guard data.topThreeDay != today else { return }
        data.topThree.removeAll { $0.done }
        data.topThreeDay = today
    }

    // MARK: Theme

    func theme(dark: Bool) -> Theme {
        let s = data.settings
        let swatch: Swatch
        if s.paletteID == "custom" {
            swatch = dark ? s.customDark : s.customLight
        } else {
            let p = Palette.find(s.paletteID)
            swatch = dark ? p.dark : p.light
        }
        return Theme(swatch: swatch, font: s.font, isDark: dark, glass: s.glass && GlassSupport.available)
    }

    // MARK: Images

    /// Saves an image as JPEG into the images folder and returns its file name.
    func saveImage(_ image: NSImage, maxDimension: CGFloat = 1400) -> String? {
        guard let cg = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        let w = CGFloat(cg.width), h = CGFloat(cg.height)
        let scale = min(1, maxDimension / max(w, h))
        let target = NSSize(width: (w * scale).rounded(), height: (h * scale).rounded())
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(target.width), pixelsHigh: Int(target.height),
                                         bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                         colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return nil }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        NSGraphicsContext.current?.imageInterpolation = .high
        NSImage(cgImage: cg, size: NSSize(width: w, height: h)).draw(in: NSRect(origin: .zero, size: target))
        NSGraphicsContext.restoreGraphicsState()
        guard let jpeg = rep.representation(using: .jpeg, properties: [.compressionFactor: 0.88]) else { return nil }
        let name = UUID().uuidString + ".jpg"
        do {
            try jpeg.write(to: imagesFolder.appendingPathComponent(name), options: .atomic)
            return name
        } catch { return nil }
    }

    func image(_ name: String?) -> NSImage? {
        guard let name, !name.isEmpty else { return nil }
        if let hit = imageCache.object(forKey: name as NSString) { return hit }
        guard let img = NSImage(contentsOf: imagesFolder.appendingPathComponent(name)) else { return nil }
        imageCache.setObject(img, forKey: name as NSString)
        return img
    }

    func deleteImage(_ name: String?) {
        guard let name, !name.isEmpty else { return }
        imageCache.removeObject(forKey: name as NSString)
        try? FileManager.default.removeItem(at: imagesFolder.appendingPathComponent(name))
    }

    // MARK: Import / export

    func exportBackup() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "Hearth-backup-\(Day.key()).json"
        guard panel.runModal() == .OK, let url = panel.url, let bytes = encoded() else { return }
        try? bytes.write(to: url, options: .atomic)
    }

    @discardableResult
    func importBackup() -> Bool {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url,
              let raw = try? Data(contentsOf: url), let decoded = Store.decodeTolerant(raw) else { return false }
        saveNow()
        let backup = folder.appendingPathComponent("dashboard-data.before-import-\(Day.key()).json")
        try? FileManager.default.removeItem(at: backup)
        try? FileManager.default.copyItem(at: fileURL, to: backup)
        data = decoded
        return true
    }

    func revealInFinder() {
        saveNow()
        NSWorkspace.shared.activateFileViewerSelecting([fileURL])
    }

    // MARK: Convenience

    var visibleHabits: [Habit] { data.habits.filter { !$0.archived } }

    func list(_ id: UUID?) -> TaskList? { data.taskLists.first { $0.id == id } }

    func toggleHabit(_ id: UUID, on day: Date = Date()) {
        guard let i = data.habits.firstIndex(where: { $0.id == id }) else { return }
        let k = Day.key(day)
        if data.habits[i].doneDays.contains(k) { data.habits[i].doneDays.remove(k) } else { data.habits[i].doneDays.insert(k) }
    }

    func toggleTask(_ id: UUID) {
        guard let i = data.tasks.firstIndex(where: { $0.id == id }) else { return }
        data.tasks[i].done.toggle()
        data.tasks[i].completedAt = data.tasks[i].done ? Date() : nil
    }

    func addTask(_ title: String, list: UUID?, starred: Bool = false, due: Date? = nil) {
        let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        let next = (data.tasks.map(\.order).max() ?? 0) + 1
        data.tasks.append(TaskItem(title: t, listID: list ?? data.taskLists.first?.id, starred: starred, due: due, order: next))
    }

    func addTopThree(_ title: String) {
        let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, data.topThree.count < 3 else { return }
        data.topThree.append(TopItem(title: t))
    }

    var allQuotes: [Quote] {
        if data.settings.onlyMyQuotes && !data.quotes.isEmpty { return data.quotes }
        return data.quotes + Library.quotes
    }

    var quoteOfTheDay: Quote {
        let q = allQuotes
        let day = Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
        let idx = ((day + data.settings.quoteOffset) % q.count + q.count) % q.count
        return q[idx]
    }
}

import Foundation
import SwiftUI

// MARK: - Day helpers

enum Day {
    static let keyFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func key(_ d: Date = Date()) -> String { keyFormatter.string(from: d) }

    /// The last `n` days ending today, oldest first.
    static func lastDays(_ n: Int, from end: Date = Date()) -> [Date] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: end)
        return (0..<n).reversed().compactMap { cal.date(byAdding: .day, value: -$0, to: today) }
    }

    static func format(_ d: Date, _ template: String) -> String {
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate(template)
        return f.string(from: d)
    }

    static func relative(to date: Date, now: Date = Date()) -> String {
        let secs = date.timeIntervalSince(now)
        if secs < -60 {
            let cal = Calendar.current
            if cal.isDateInToday(date) { return "today" }
            return "passed"
        }
        if secs < 60 { return "now" }
        let mins = Int(secs / 60)
        if mins < 60 { return "in \(mins) minute\(mins == 1 ? "" : "s")" }
        let hours = mins / 60
        if hours < 24 { return "in \(hours) hour\(hours == 1 ? "" : "s")" }
        let days = daysUntil(date, now: now)
        if days == 1 { return "tomorrow" }
        return "in \(days) days"
    }

    static func daysUntil(_ date: Date, now: Date = Date()) -> Int {
        let cal = Calendar.current
        return cal.dateComponents([.day], from: cal.startOfDay(for: now), to: cal.startOfDay(for: date)).day ?? 0
    }
}

// MARK: - Records

struct TopItem: Codable, Identifiable, Hashable {
    var id = UUID()
    var title: String
    var done = false
}

struct TaskList: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var colorHex: String
    var initial: String { String(name.trimmingCharacters(in: .whitespaces).prefix(1)).uppercased() }
}

struct TaskItem: Codable, Identifiable, Hashable {
    var id = UUID()
    var title: String
    var listID: UUID?
    var done = false
    var starred = false
    var due: Date?
    var notes = ""
    var created = Date()
    var completedAt: Date?
    var order: Double = 0
}

struct Habit: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var emoji: String
    var doneDays: Set<String> = []
    var archived = false
    func isDone(_ d: Date = Date()) -> Bool { doneDays.contains(Day.key(d)) }
}

enum MediaType: String, Codable, CaseIterable, Identifiable {
    case book, show, movie, game, audiobook, podcast
    var id: String { rawValue }
    var label: String {
        switch self {
        case .book: return "Book"
        case .show: return "Show"
        case .movie: return "Movie"
        case .game: return "Game"
        case .audiobook: return "Audiobook"
        case .podcast: return "Podcast"
        }
    }
    var plural: String { self == .show ? "Shows" : label + "s" }
    var symbol: String {
        switch self {
        case .book: return "book.closed"
        case .show: return "tv"
        case .movie: return "film"
        case .game: return "gamecontroller"
        case .audiobook: return "headphones"
        case .podcast: return "mic"
        }
    }
    var creatorLabel: String {
        switch self {
        case .book, .audiobook: return "Author"
        case .show, .podcast: return "Network / host"
        case .movie: return "Director"
        case .game: return "Studio"
        }
    }
}

enum MediaStatus: String, Codable, CaseIterable, Identifiable {
    case enjoying, upNext, paused, finished
    var id: String { rawValue }
    var label: String {
        switch self {
        case .enjoying: return "Enjoying"
        case .upNext: return "Up next"
        case .paused: return "Paused"
        case .finished: return "Finished"
        }
    }
}

struct MediaItem: Codable, Identifiable, Hashable {
    var id = UUID()
    var title: String
    var creator = ""
    var type: MediaType = .book
    var status: MediaStatus = .enjoying
    var rating = 0
    var progress = ""
    var notes = ""
    var coverFile: String?
    var added = Date()
    var finishedAt: Date?
}

struct JournalEntry: Codable, Identifiable, Hashable {
    var id = UUID()
    var date = Date()
    var title = ""
    var body = ""
    var mood: Int?
    var prompt: String?
    var font: AppFont = .serif
    var inkHex = ""
    var paperHex = ""
    var photos: [String] = []
}

struct Countdown: Codable, Identifiable, Hashable {
    var id = UUID()
    var title: String
    var emoji: String
    var date: Date
    var note = ""
    var showBanner = true
    var dismissedBanner = false
}

struct QuickLink: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var url: String
    var emoji = ""
}

struct PhotoCard: Codable, Hashable {
    var file: String?
    var caption = ""
}

struct Quote: Codable, Identifiable, Hashable {
    var id = UUID()
    var text: String
    var author: String
}

struct FocusSession: Codable, Identifiable, Hashable {
    var id = UUID()
    var start: Date
    var minutes: Int
    var label: String
}

struct FocusSettings: Codable, Hashable {
    var focusMinutes = 25
    var shortBreak = 5
    var longBreak = 15
    var longEvery = 4
    var autoStartBreaks = false
    var sound = true
}

enum HomeCard: String, Codable, CaseIterable, Identifiable {
    case enjoying, plate, habits, notes, countdowns, links, photo, focus
    var id: String { rawValue }
    var label: String {
        switch self {
        case .enjoying: return "Currently Enjoying"
        case .plate: return "On Your Plate"
        case .habits: return "Habits"
        case .notes: return "Notes"
        case .countdowns: return "Countdowns"
        case .links: return "Quick Links"
        case .photo: return "Photo"
        case .focus: return "Focus Timer"
        }
    }
    var symbol: String {
        switch self {
        case .enjoying: return "heart"
        case .plate: return "checklist"
        case .habits: return "leaf"
        case .notes: return "note.text"
        case .countdowns: return "hourglass"
        case .links: return "link"
        case .photo: return "photo"
        case .focus: return "timer"
        }
    }
}

struct AppSettings: Codable {
    var name = ""
    var onboarded = false
    var paletteID = "default"
    var appearance: AppearanceMode = .system
    var font: AppFont = .classic
    var customLight = Palette.all[0].light
    var customDark = Palette.all[0].dark
    var homeCards: [HomeCard] = HomeCard.allCases
    var hiddenCards: [HomeCard] = [.photo, .focus]
    var focus = FocusSettings()
    var onlyMyQuotes = false
    var quoteOffset = 0
    /// Liquid Glass theme (macOS 26+). Missing in older files decodes to false via Store.decodeTolerant.
    var glass = false
}

struct DashboardData: Codable {
    var schema = 1
    var settings = AppSettings()
    var topThree: [TopItem] = []
    var topThreeDay = Day.key()
    var taskLists: [TaskList] = [TaskList(name: "Personal", colorHex: Swatches.lists[0])]
    var tasks: [TaskItem] = []
    var habits: [Habit] = []
    var media: [MediaItem] = []
    var journal: [JournalEntry] = []
    var notesRTF: Data?
    var countdowns: [Countdown] = []
    var quickLinks: [QuickLink] = []
    var photo = PhotoCard()
    var quotes: [Quote] = []
    var focusLog: [FocusSession] = []
}

// MARK: - Navigation

enum Page: String, CaseIterable, Identifiable {
    case home, journal, working, consuming, settings
    var id: String { rawValue }
    var title: String {
        switch self {
        case .home: return "Home"
        case .journal: return "Checking In"
        case .working: return "Working"
        case .consuming: return "Consuming"
        case .settings: return "Settings"
        }
    }
    var symbol: String {
        switch self {
        case .home: return "house"
        case .journal: return "book.closed"
        case .working: return "scope"
        case .consuming: return "heart"
        case .settings: return "gearshape"
        }
    }
}

enum WorkTab: String, CaseIterable, Identifiable {
    case tasks = "Tasks", focus = "Focus", habits = "Habits"
    var id: String { rawValue }
}

@Observable final class Nav {
    static let shared = Nav()
    var page: Page = Page(rawValue: ProcessInfo.processInfo.environment["HEARTH_PAGE"] ?? "") ?? .home
    var workTab: WorkTab = .tasks
    var selectedListID: UUID?
    var mediaFilter: MediaType?

    func go(_ p: Page, work: WorkTab? = nil) {
        withAnimation(.easeInOut(duration: 0.18)) {
            page = p
            if let work { workTab = work }
        }
    }
}

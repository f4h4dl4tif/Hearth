import Foundation
import AppKit

/// Built-in content: quotes, journal prompts and the optional starter examples.
enum Library {
    static let quotes: [Quote] = [
        Quote(text: "Be curious, not judgmental.", author: "Walt Whitman (attributed)"),
        Quote(text: "Simplicity is the ultimate sophistication.", author: "Leonardo da Vinci (attributed)"),
        Quote(text: "Nothing is worth more than this day.", author: "Johann Wolfgang von Goethe"),
        Quote(text: "Well done is better than well said.", author: "Benjamin Franklin"),
        Quote(text: "The secret of getting ahead is getting started.", author: "Mark Twain (attributed)"),
        Quote(text: "Adopt the pace of nature: her secret is patience.", author: "Ralph Waldo Emerson"),
        Quote(text: "What you do today can improve all your tomorrows.", author: "Ralph Marston"),
        Quote(text: "It always seems impossible until it's done.", author: "Nelson Mandela"),
        Quote(text: "Wherever you go, go with all your heart.", author: "Confucius"),
        Quote(text: "Little by little, one travels far.", author: "J.R.R. Tolkien"),
        Quote(text: "Rest is not idleness.", author: "John Lubbock"),
        Quote(text: "Act as if what you do makes a difference. It does.", author: "William James"),
        Quote(text: "Happiness depends upon ourselves.", author: "Aristotle"),
        Quote(text: "The best way out is always through.", author: "Robert Frost"),
        Quote(text: "Keep your face always toward the sunshine.", author: "Walt Whitman"),
        Quote(text: "Do what you can, with what you have, where you are.", author: "Theodore Roosevelt"),
        Quote(text: "Not all those who wander are lost.", author: "J.R.R. Tolkien"),
        Quote(text: "Life is really simple, but we insist on making it complicated.", author: "Confucius"),
        Quote(text: "Each day provides its own gifts.", author: "Marcus Aurelius"),
        Quote(text: "Dwell on the beauty of life.", author: "Marcus Aurelius"),
        Quote(text: "Knowing yourself is the beginning of all wisdom.", author: "Aristotle"),
        Quote(text: "Turn your wounds into wisdom.", author: "Oprah Winfrey"),
        Quote(text: "Begin anywhere.", author: "John Cage"),
        Quote(text: "Almost everything will work again if you unplug it for a few minutes, including you.", author: "Anne Lamott"),
        Quote(text: "How we spend our days is how we spend our lives.", author: "Annie Dillard"),
        Quote(text: "In the middle of difficulty lies opportunity.", author: "Albert Einstein (attributed)"),
        Quote(text: "Slow down and everything you are chasing will come around and catch you.", author: "John De Paola"),
        Quote(text: "You can't use up creativity. The more you use, the more you have.", author: "Maya Angelou"),
        Quote(text: "Small deeds done are better than great deeds planned.", author: "Peter Marshall"),
        Quote(text: "The present moment is filled with joy and happiness.", author: "Thich Nhat Hanh"),
    ]

    static let prompts: [String] = [
        "What made you smile today, even a little?",
        "What's taking up the most space in your head right now?",
        "Describe a small moment you want to remember.",
        "What are you looking forward to this week?",
        "What would make tomorrow feel lighter?",
        "Who are you grateful for today, and why?",
        "What did your body need today? Did it get it?",
        "What's something you're proud of that nobody saw?",
        "If today had a colour, what would it be?",
        "What can you let go of tonight?",
        "What's a boundary you kept, or wish you had?",
        "Write about a place that feels like home.",
        "What are you curious about lately?",
        "What did you learn about yourself this week?",
        "What drained your energy today? What restored it?",
        "Describe your ideal slow Saturday morning.",
        "What's one kind thing you can do for yourself tomorrow?",
        "What's a song, book or show that matches your mood?",
        "What worry turned out smaller than you expected?",
        "Three things you noticed on your walk today.",
        "What does 'enough' look like for you right now?",
        "Write a short letter to yourself a year from now.",
        "Where did you feel most like yourself today?",
        "What would you do with a free afternoon?",
        "What are you carrying that isn't yours to carry?",
    ]

    static let moods: [(emoji: String, label: String)] = [
        ("😔", "Low"), ("😕", "Meh"), ("😐", "Okay"), ("🙂", "Good"), ("😊", "Great"),
    ]

    // MARK: Starter examples

    static func seed(into d: inout DashboardData) {
        let cal = Calendar.current
        let now = Date()
        func days(_ n: Int, hour: Int = 9) -> Date {
            let base = cal.date(byAdding: .day, value: n, to: cal.startOfDay(for: now)) ?? now
            return cal.date(bySettingHour: hour, minute: 0, second: 0, of: base) ?? base
        }

        let personal = TaskList(name: "Personal", colorHex: Swatches.lists[0])
        let work = TaskList(name: "Work", colorHex: Swatches.lists[1])
        let home = TaskList(name: "Home", colorHex: Swatches.lists[3])
        d.taskLists = [personal, work, home]
        d.tasks = [
            TaskItem(title: "Mum's birthday is next month — order a gift this week", listID: personal.id, starred: true, order: 1),
            TaskItem(title: "Prep first draft of the presentation deck", listID: work.id, starred: true, due: days(4), order: 2),
            TaskItem(title: "Finish the book before book club", listID: personal.id, order: 3),
            TaskItem(title: "Vet appointment · pick up prescription", listID: personal.id, due: days(2), order: 4),
            TaskItem(title: "Restring the guitar before Sunday", listID: personal.id, order: 5),
            TaskItem(title: "Reply to the team about Q3 planning", listID: work.id, order: 6),
            TaskItem(title: "Repot the monstera", listID: home.id, order: 7),
        ]
        d.topThree = [TopItem(title: "Water plants", done: true), TopItem(title: "Send weekly update email"), TopItem(title: "Clean the kitchen")]
        let today = Day.key()
        d.habits = [
            Habit(name: "Workout for 30 minutes", emoji: "💪", doneDays: Set(Day.lastDays(6).dropLast().enumerated().filter { $0.offset % 2 == 0 }.map { Day.key($0.element) })),
            Habit(name: "Read 2 chapters", emoji: "📚", doneDays: Set(Day.lastDays(5).dropLast().map { Day.key($0) })),
            Habit(name: "Drink 8 glasses of water", emoji: "💧", doneDays: [today]),
            Habit(name: "Touch grass", emoji: "🌿"),
        ]
        d.media = [
            MediaItem(title: "The Quiet Orchard", creator: "M. Haldane", type: .book, status: .enjoying, progress: "Chapter 12"),
            MediaItem(title: "Harbour Lights", creator: "Season 2", type: .show, status: .enjoying, progress: "S2 E4"),
            MediaItem(title: "Paper Kingdoms", creator: "Lumen Games", type: .game, status: .enjoying, rating: 4),
            MediaItem(title: "A Year of Small Things", creator: "Read by J. Okafor", type: .audiobook, status: .enjoying, progress: "62%"),
            MediaItem(title: "North Wind", creator: "R. Castellanos", type: .book, status: .upNext),
            MediaItem(title: "Saltwater", creator: "E. Lindqvist", type: .movie, status: .finished, rating: 5, finishedAt: days(-12)),
        ]
        d.countdowns = [
            Countdown(title: "Weekend getaway", emoji: "🏕️", date: days(3, hour: 8), note: "Pack the tent the night before"),
            Countdown(title: "Concert night", emoji: "🎶", date: days(19, hour: 19)),
            Countdown(title: "Sam's birthday", emoji: "🎂", date: days(34)),
        ]
        d.quickLinks = [
            QuickLink(name: "Calendar", url: "https://calendar.google.com", emoji: "📅"),
            QuickLink(name: "Mail", url: "https://mail.google.com", emoji: "✉️"),
            QuickLink(name: "Wikipedia", url: "https://wikipedia.org", emoji: "📖"),
            QuickLink(name: "Recipes", url: "https://www.bbcgoodfood.com", emoji: "🍲"),
        ]
        d.journal = [
            JournalEntry(date: days(-1, hour: 21), title: "A slow evening",
                         body: "Made soup, called Mum, and finally sat outside for twenty minutes without my phone. It felt like more time than it was.",
                         mood: 3, prompt: "What made you smile today, even a little?", font: .serif),
        ]
        d.notesRTF = starterNotes()
    }

    static func starterNotes() -> Data? {
        let base = NSFont.systemFont(ofSize: 13.5)
        let bold = NSFontManager.shared.convert(base, toHaveTrait: .boldFontMask)
        let s = NSMutableAttributedString()
        s.append(NSAttributedString(string: "Want to try that new ramen place downtown — ask Carly what it was called\n\n", attributes: [.font: bold]))
        s.append(NSAttributedString(string: "Look up hiking trails for the fall\n\n", attributes: [.font: base]))
        s.append(NSAttributedString(string: "Gift ideas\n", attributes: [.font: bold]))
        s.append(NSAttributedString(string: "• Pottery class voucher\n• Linen apron\n• Good olive oil", attributes: [.font: base]))
        return try? s.data(from: NSRange(location: 0, length: s.length), documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf])
    }
}

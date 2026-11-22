import Foundation
import AppKit
import SwiftUI
import UserNotifications

/// Pomodoro timer. Uses an end date so it stays accurate when the app is idle.
@Observable final class FocusTimer {
    static let shared = FocusTimer()

    enum Mode: String, CaseIterable, Identifiable {
        case focus = "Focus", short = "Short break", long = "Long break"
        var id: String { rawValue }
    }

    var mode: Mode = .focus
    var running = false
    var remaining: TimeInterval = 25 * 60
    var completedFocusRounds = 0
    var label = ""

    @ObservationIgnored private var endDate: Date?
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var sessionStart: Date?
    @ObservationIgnored private var askedNotifications = false

    private var settings: FocusSettings { Store.shared.data.settings.focus }

    var total: TimeInterval {
        switch mode {
        case .focus: return TimeInterval(settings.focusMinutes * 60)
        case .short: return TimeInterval(settings.shortBreak * 60)
        case .long: return TimeInterval(settings.longBreak * 60)
        }
    }

    var progress: Double { total > 0 ? 1 - remaining / total : 0 }

    var display: String {
        let s = max(0, Int(remaining.rounded(.up)))
        return String(format: "%02d:%02d", s / 60, s % 60)
    }

    func start() {
        if !askedNotifications {
            askedNotifications = true
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
        }
        if remaining <= 0 { remaining = total }
        if mode == .focus && sessionStart == nil { sessionStart = Date() }
        endDate = Date().addingTimeInterval(remaining)
        running = true
        timer?.invalidate()
        let t = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    func pause() {
        running = false
        timer?.invalidate(); timer = nil
        if let endDate { remaining = max(0, endDate.timeIntervalSinceNow) }
        endDate = nil
    }

    func toggle() { running ? pause() : start() }

    func reset() {
        pause()
        remaining = total
        sessionStart = nil
    }

    func setMode(_ m: Mode) {
        pause()
        mode = m
        remaining = total
        sessionStart = nil
    }

    func skip() { finish(logged: false) }

    /// Called when durations change in settings.
    func refreshIfIdle() { if !running { remaining = total } }

    private func tick() {
        guard let endDate else { return }
        remaining = max(0, endDate.timeIntervalSinceNow)
        if remaining <= 0 { finish(logged: true) }
    }

    private func finish(logged: Bool) {
        let wasMode = mode
        pause()
        if wasMode == .focus {
            if logged {
                let mins = settings.focusMinutes
                Store.shared.data.focusLog.append(FocusSession(start: sessionStart ?? Date().addingTimeInterval(-Double(mins * 60)), minutes: mins, label: label))
                if Store.shared.data.focusLog.count > 500 { Store.shared.data.focusLog.removeFirst(Store.shared.data.focusLog.count - 500) }
            }
            completedFocusRounds += 1
            mode = completedFocusRounds % max(1, settings.longEvery) == 0 ? .long : .short
        } else {
            mode = .focus
        }
        sessionStart = nil
        remaining = total
        if logged { announce(finished: wasMode) }
        if logged && wasMode == .focus && settings.autoStartBreaks { start() }
    }

    private func announce(finished: Mode) {
        if settings.sound { NSSound(named: finished == .focus ? "Glass" : "Hero")?.play() }
        NSApp.requestUserAttention(.informationalRequest)
        let content = UNMutableNotificationContent()
        content.title = finished == .focus ? "Focus session done" : "Break's over"
        content.body = finished == .focus ? "Nice work. Time for a breather." : "Ready when you are."
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
    }

    var todayMinutes: Int {
        Store.shared.data.focusLog.filter { Calendar.current.isDateInToday($0.start) }.reduce(0) { $0 + $1.minutes }
    }
}

struct FocusRing: View {
    @Environment(\.theme) private var t
    var progress: Double
    var lineWidth: CGFloat = 10
    var body: some View {
        ZStack {
            Circle().stroke(t.subtle.opacity(2.2), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.001, progress))
                .stroke(t.accent, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.25), value: progress)
        }
    }
}

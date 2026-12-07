import Foundation

/// What the listener has heard: finished episodes, resume positions, listening days.
@MainActor
final class ProgressStore: ObservableObject {
    static let shared = ProgressStore()

    @Published private(set) var completed: Set<String>
    @Published private(set) var positions: [String: Double]
    @Published private(set) var listenDays: Set<String>
    @Published private(set) var lastEpisode: String?

    private let defaults = UserDefaults.standard
    private var lastSave = Date.distantPast

    private init() {
        if Demo.isOn {
            let demo = Demo.progress()
            completed = demo.completed
            positions = demo.positions
            listenDays = demo.days
            lastEpisode = demo.last
            return
        }
        completed = Set(defaults.stringArray(forKey: "progress.completed") ?? [])
        positions = defaults.dictionary(forKey: "progress.positions") as? [String: Double] ?? [:]
        listenDays = Set(defaults.stringArray(forKey: "progress.days") ?? [])
        lastEpisode = defaults.string(forKey: "progress.last")
    }

    func position(of episode: Episode) -> Double { positions[episode.id] ?? 0 }

    func fraction(of episode: Episode) -> Double {
        if completed.contains(episode.id) { return 1 }
        guard episode.duration > 0 else { return 0 }
        return min(position(of: episode) / episode.duration, 1)
    }

    func fraction(of story: Story) -> Double {
        let total = story.duration
        guard total > 0 else { return 0 }
        let heard = story.episodes.reduce(0) { $0 + fraction(of: $1) * $1.duration }
        return min(heard / total, 1)
    }

    func isDone(_ story: Story) -> Bool {
        !story.episodes.isEmpty && story.episodes.allSatisfy { completed.contains($0.id) }
    }

    /// First episode of the story not finished yet.
    func nextEpisode(in story: Story) -> Episode? {
        story.episodes.first { !completed.contains($0.id) } ?? story.episodes.first
    }

    func record(position: Double, of episode: Episode, force: Bool = false) {
        positions[episode.id] = position
        lastEpisode = episode.id
        listenDays.insert(Self.dayKey(.now))
        guard force || Date.now.timeIntervalSince(lastSave) > 5 else { return }
        save()
    }

    func markCompleted(_ episode: Episode) {
        if completed.isEmpty && !defaults.bool(forKey: "verse.offered") && !DailyVerse.isOn {
            defaults.set(true, forKey: "verse.offered")
            offerVerseReminder = true
        }
        completed.insert(episode.id)
        positions[episode.id] = 0
        save()
    }

    /// Days with some listening among the last seven (today included).
    var daysThisWeek: Int {
        (0..<7).filter { offset in
            guard let day = Calendar.current.date(byAdding: .day, value: -offset, to: .now) else { return false }
            return listenDays.contains(Self.dayKey(day))
        }.count
    }

    /// Set once, right after the first finished episode: the moment to offer the morning verse.
    @Published var offerVerseReminder = false

    /// Days in a row (ending today or yesterday) with some listening.
    var streak: Int {
        var day = Date.now
        if !listenDays.contains(Self.dayKey(day)) {
            day = Calendar.current.date(byAdding: .day, value: -1, to: day) ?? day
        }
        var count = 0
        while listenDays.contains(Self.dayKey(day)) {
            count += 1
            day = Calendar.current.date(byAdding: .day, value: -1, to: day) ?? day
        }
        return count
    }

    private func save() {
        guard !Demo.isOn else { return }
        lastSave = .now
        defaults.set(Array(completed), forKey: "progress.completed")
        defaults.set(positions, forKey: "progress.positions")
        defaults.set(Array(listenDays), forKey: "progress.days")
        defaults.set(lastEpisode, forKey: "progress.last")
    }

    nonisolated static func dayKey(_ date: Date) -> String {
        let c = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        return "\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)"
    }
}

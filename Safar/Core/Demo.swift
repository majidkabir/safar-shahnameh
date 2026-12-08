import Foundation

/// Demo mode for screenshots: launch with `-demo YES -screen <name>`.
/// Fills stories with sample episodes and some listening progress. Nothing is saved.
enum Demo {
    static let isOn = UserDefaults.standard.bool(forKey: "demo")
    static var screen: String? { UserDefaults.standard.string(forKey: "screen") }

    /// The catalog now carries the real lessons; demo mode only adds the links that are not set yet.
    static func fill(_ data: CatalogData) -> CatalogData {
        var data = data
        data.classURL = "https://example.org/class"
        data.siteURL = "https://safar-shahnameh.example"
        return data
    }

    /// The lesson the screenshots open.
    static let story = "death-rostam"
    static let episode = "death-rostam.3"

    static func progress() -> (completed: Set<String>, positions: [String: Double], days: Set<String>, last: String?) {
        var completed = Set<String>()
        for n in 1...19 { completed.insert("siavash.\(n)") }
        for n in 1...11 { completed.insert("kaykhosrow.\(n)") }
        var days = Set<String>()
        for d in 0..<6 {
            if let day = Calendar.current.date(byAdding: .day, value: -d, to: .now) { days.insert(ProgressStore.dayKey(day)) }
        }
        return (completed, [Demo.episode: 215], days, Demo.episode)
    }
}

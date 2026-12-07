import Foundation

/// Demo mode for screenshots: launch with `-demo YES -screen <name>`.
/// Fills stories with sample episodes and some listening progress. Nothing is saved.
enum Demo {
    static let isOn = UserDefaults.standard.bool(forKey: "demo")
    static var screen: String? { UserDefaults.standard.string(forKey: "screen") }

    private static let titles = [
        "درآمد داستان", "شخصیت‌ها و انگیزه‌هایشان", "گره داستان", "خوانش بیت‌های کلیدی",
        "معنای نمادین", "سرنوشت و اختیار", "پایان و پیام داستان",
    ]
    private static let questions = [
        "چرا رستم سهراب را نشناخت؟", "نوشدارو در این داستان نماد چیست؟", nil, nil,
    ]

    static func fill(_ data: CatalogData) -> CatalogData {
        var data = data
        for i in data.stories.indices where data.stories[i].episodes.isEmpty {
            let story = data.stories[i]
            let count = 3 + (story.title.count % 4)
            data.stories[i].episodes = (0..<count).map { n in
                let clips = (0..<3).map { k in
                    Clip(file: "demo.m4a", duration: Double(120 + (n * 37 + k * 53) % 160),
                         question: story.id == "rostam-sohrab" && k == 0 ? questions[n % questions.count] : nil,
                         refs: story.id == "rostam-sohrab" ? ["siavash", "rostam-esfandiar"] : nil,
                         text: story.id == "rostam-sohrab" ? "(نمونهٔ متن خودکار) در این بخش می‌بینیم که رستم چرا نشانِ پسر را نمی‌شناسد…" : nil)
                }
                return Episode(id: "\(story.id).\(n + 1)", title: titles[n % titles.count], clips: clips,
                               summaryEn: story.id == "rostam-sohrab" && n == 1
                                   ? "Why does Rostam not recognise his son? Fate, pride and a missing token." : nil)
            }
        }
        data.asides = [
            Episode(id: "aside.1", title: "نخستین بار که شاهنامه خواندم",
                    clips: [Clip(file: "demo.m4a", duration: 260, question: nil)]),
            Episode(id: "aside.2", title: "شاهنامه‌خوانی شب یلدا در خانهٔ مادربزرگ",
                    clips: [Clip(file: "demo.m4a", duration: 190, question: nil)]),
            Episode(id: "aside.3", title: "چرا رستم را دوست داریم",
                    clips: [Clip(file: "demo.m4a", duration: 310, question: nil)]),
        ]
        data.classURL = "https://example.org/class"
        data.siteURL = "https://safar-shahnameh.example"
        return data
    }

    static func progress() -> (completed: Set<String>, positions: [String: Double], days: Set<String>, last: String?) {
        let done = ["kiumars", "hushang", "tahmuras", "jamshid", "zahhak", "fereydun", "zal-simorgh", "zal-rudabeh"]
        var completed = Set<String>()
        for id in done { for n in 1...7 { completed.insert("\(id).\(n)") } }
        for n in 1...4 { completed.insert("haft-khan.\(n)") }
        completed.insert("rostam-sohrab.1")
        var days = Set<String>()
        for d in 0..<6 {
            if let day = Calendar.current.date(byAdding: .day, value: -d, to: .now) { days.insert(ProgressStore.dayKey(day)) }
        }
        return (completed, ["rostam-sohrab.2": 260], days, "rostam-sohrab.2")
    }
}

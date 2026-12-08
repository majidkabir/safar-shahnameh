import Foundation

/// All content: eras, stories with their episodes, characters and verses.
/// Ships inside the app (Resources/catalog.json); a newer copy can come from `remoteURL`.
@MainActor
final class Catalog: ObservableObject {
    static let shared = Catalog()

    /// Where the published catalog lives once the clips are on the server. nil = bundled only.
    static let remoteURL: URL? = nil

    @Published private(set) var data: CatalogData

    private static var cacheFile: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("catalog.json")
    }

    private init() {
        var loaded = Catalog.bundled()
        if !Demo.isOn, let cached = try? Data(contentsOf: Catalog.cacheFile),
           let remote = try? JSONDecoder().decode(CatalogData.self, from: cached),
           remote.version >= loaded.version {
            loaded = remote
        }
        if Demo.isOn { loaded = Demo.fill(loaded) }
        data = loaded
    }

    private static func bundled() -> CatalogData {
        guard let url = Bundle.main.url(forResource: "catalog", withExtension: "json"),
              let raw = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(CatalogData.self, from: raw) else {
            return CatalogData(version: 0, audioBase: nil, eras: [], stories: [], heroes: [], verses: [])
        }
        return decoded
    }

    func refresh() async {
        guard !Demo.isOn, let url = Catalog.remoteURL,
              let (raw, response) = try? await URLSession.shared.data(from: url),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let remote = try? JSONDecoder().decode(CatalogData.self, from: raw) else { return }
        try? FileManager.default.createDirectory(at: Catalog.cacheFile.deletingLastPathComponent(),
                                                 withIntermediateDirectories: true)
        try? raw.write(to: Catalog.cacheFile)
        data = remote
    }

    // MARK: Lookups

    func story(_ id: String) -> Story? {
        id == Catalog.asidesID ? asidesStory : data.stories.first { $0.id == id }
    }

    static let asidesID = "asides"
    /// The asides shelf, playable like a story.
    var asidesStory: Story? {
        guard let asides = data.asides, !asides.isEmpty else { return nil }
        return Story(id: Catalog.asidesID, era: "", title: "حاشیه‌های استاد", symbol: "quote.bubble.fill",
                     characters: [], summary: "", episodes: asides)
    }

    /// The next story on the journey that has episodes.
    func storyAfter(_ id: String) -> Story? {
        let all = journey
        guard let i = all.firstIndex(where: { $0.id == id }) else { return nil }
        return all.dropFirst(i + 1).first { !$0.episodes.isEmpty }
    }

    var classURL: URL? {
        guard let raw = data.classURL, var parts = URLComponents(string: raw) else { return nil }
        parts.queryItems = (parts.queryItems ?? []) + [URLQueryItem(name: "ref", value: "app")]
        return parts.url
    }
    func hero(_ id: String) -> Hero? { data.heroes.first { $0.id == id } }
    func era(_ id: String) -> Era? { data.eras.first { $0.id == id } }

    func stories(in era: Era) -> [Story] { era.stories.compactMap(story) }
    func stories(with heroID: String) -> [Story] { data.stories.filter { $0.characters.contains(heroID) } }
    func verses(of storyID: String) -> [Verse] { data.verses.filter { $0.story == storyID } }

    /// Stories in reading order, across all eras.
    var journey: [Story] { data.eras.flatMap(stories(in:)) }

    func episode(_ id: String) -> (Story, Episode)? {
        for story in data.stories {
            if let episode = story.episodes.first(where: { $0.id == id }) { return (story, episode) }
        }
        return nil
    }

    func url(for clip: Clip) -> URL? { url(forPath: clip.file) }

    /// Where to play a file from: the downloaded copy if there is one, else the server.
    func url(forPath path: String) -> URL? {
        Downloads.localURL(forPath: path) ?? remoteURL(forPath: path)
    }

    func remoteURL(forPath path: String) -> URL? {
        if path.hasPrefix("http") { return URL(string: path) }
        guard let base = data.audioBase, let root = URL(string: base) else { return nil }
        return root.appendingPathComponent(path)
    }

    var siteURL: URL? { data.siteURL.flatMap(URL.init(string:)) }

    /// Same verse for everyone on a given day, cycling through all verses.
    /// One verse per day of the Persian year, in the poem's own order: Nowruz opens with «به نام خداوند جان و خرد»,
    /// Esfand ends with the fall of the Sasanians. Tehran's calendar day, so everyone everywhere (and the Telegram
    /// post by tools/post_verse.py) gets the same verse on the same day.
    func verseOfDay(_ date: Date = .now) -> Verse? {
        guard !data.verses.isEmpty else { return nil }
        // The leap day (Esfand 30) repeats the last verse rather than starting the year early.
        return data.verses[min(Catalog.persianDayOfYear(date), data.verses.count) - 1]
    }

    /// 1 on 1 Farvardin … 365 (366 in a leap year) on the last day of Esfand, in Tehran.
    static func persianDayOfYear(_ date: Date) -> Int {
        var cal = Calendar(identifier: .persian)
        cal.timeZone = TimeZone(identifier: "Asia/Tehran") ?? .current
        return max(1, cal.ordinality(of: .day, in: .year, for: date) ?? 1)
    }

    /// The verse a story page shows: the line the story is known by, else its first.
    func featuredVerse(of storyID: String) -> Verse? {
        let all = verses(of: storyID)
        return all.first { $0.featured == true } ?? all.first
    }
}

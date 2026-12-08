import Foundation

/// One cleaned clip of the teacher's analysis (made by the pipeline in tools/).
struct Clip: Codable, Hashable {
    let file: String
    let duration: Double
    /// A student's question, rewritten, that this clip answers. Shown above the player.
    let question: String?
    /// Other stories she connects to in this clip («پیوندها»).
    var refs: [String]? = nil
    /// Automatic transcript of the clip (Whisper), shown labelled as automatic.
    var text: String? = nil
}

/// A couplet she reads in a lesson, and roughly when (seconds into the episode). The text is the
/// poem's, not the transcript's; the time is estimated from where the couplet falls in her speech.
struct EpisodeVerse: Codable, Hashable {
    let t: Double
    let first: String
    let second: String
    var ref: Int? = nil
}

/// A short listening unit (5–10 min) made of consecutive clips about one story.
struct Episode: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let clips: [Clip]
    /// One English sentence for listeners whose Persian is weaker.
    var summaryEn: String? = nil
    /// The whole episode as one gapless file (clips then only give card timings).
    var file: String? = nil
    /// The couplets read in this lesson, in the order she reads them.
    var verses: [EpisodeVerse]? = nil
    var duration: Double { clips.reduce(0) { $0 + $1.duration } }
}

/// A public-domain manuscript painting for a story (see docs/IMAGES.md).
struct Painting: Codable, Hashable {
    let file: String
    let credit: String
    let url: String
    /// Persian description for VoiceOver.
    var alt: String? = nil
}

struct Story: Codable, Identifiable, Hashable {
    let id: String
    let era: String
    let title: String
    let symbol: String
    let characters: [String]
    let summary: String
    var episodes: [Episode]
    var painting: Painting? = nil
    var duration: Double { episodes.reduce(0) { $0 + $1.duration } }
}

struct Era: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let stories: [String]
}

struct Relation: Codable, Hashable {
    let label: String
    let id: String
}

/// A Shahnameh character ("Character" is taken by Swift).
struct Hero: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let epithet: String
    let about: String
    let relations: [Relation]
}

struct Verse: Codable, Identifiable, Hashable {
    let id: String
    let first: String
    let second: String
    let story: String?
    var clip: Clip? = nil
    /// The story's signature verse, shown on its page.
    var featured: Bool? = nil
    /// Couplet number in the Ganjoor text, so every verse can be checked against the source.
    var ref: Int? = nil
}

struct CatalogData: Codable {
    var version: Int
    var audioBase: String?
    var eras: [Era]
    var stories: [Story]
    var heroes: [Hero]
    var verses: [Verse]
    /// Her personal stories and tangents, kept as their own shelf.
    var asides: [Episode]? = nil
    /// Sign-up page for her live classes (a ?ref= code is added per channel).
    var classURL: String? = nil
    /// Public web address shown on share cards (web player).
    var siteURL: String? = nil
    /// Credit as she has chosen it (full name, first name or pen name).
    var narrator: String? = nil
    var narratorTitle: String? = nil
}

enum Route: Hashable {
    case story(String)
    case hero(String)
}

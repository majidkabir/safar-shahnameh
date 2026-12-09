import SwiftUI

struct StoryView: View {
    let story: Story
    @EnvironmentObject private var catalog: Catalog
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var player: Player

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                hero
                VStack(spacing: 20) {
                    Text(story.summary)
                        .font(.body)
                        .lineSpacing(6)
                        .foregroundStyle(Color.ink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .card()
                    if let verse = catalog.featuredVerse(of: story.id) { VerseCard(verse: verse, compact: true) }
                    if !story.characters.isEmpty { characters }
                    episodes
                    if !questions.isEmpty { questionIndex }
                }
                .padding(.horizontal, 18)
            }
            .padding(.bottom, 30)
        }
        .firmBottomEdge()
        // The lapis header runs up under the status bar instead of leaving a parchment band above it.
        .ignoresSafeArea(edges: .top)
        .background(Color.parchment.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
    }

    private var hero: some View {
        let era = catalog.era(story.era)
        let painting = Paintings.image(for: story)
        return VStack(spacing: 10) {
            if painting == nil {
                Medallion(symbol: story.symbol, size: 92, done: progress.isDone(story))
            }
            Text(story.title)
                .font(Fonts.nastaliq(34))
                .foregroundStyle(Color.goldLight)
                .multilineTextAlignment(.center)
                .lineLimit(3)
                .accessibilityAddTraits(.isHeader)
            if let era { Text(era.title).font(.subheadline).foregroundStyle(.white.opacity(0.75)) }
            if !story.episodes.isEmpty {
                Text("\(story.episodes.count.fa) درس، \(Format.minutes(story.duration))")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.white.opacity(0.75))
                Button {
                    player.play(story)
                } label: {
                    Label(progress.fraction(of: story) > 0 ? "ادامهٔ داستان" : "شروع داستان", systemImage: "play.fill")
                }
                .buttonStyle(GoldButtonStyle())
                .frame(maxWidth: 260)
                .padding(.top, 6)
                DownloadButton(story: story)
            }
        }
        .padding(.top, painting == nil ? 130 : 300)
        .padding(.bottom, 28)
        .frame(maxWidth: .infinity)
        .background {
            ZStack(alignment: .top) {
                LinearGradient(colors: [story.tones.mid, story.tones.deep], startPoint: .top, endPoint: .bottom)
                ManuscriptBackground(tint: story.tones.glow, opacity: 0.12)
                if let painting {
                    Color.clear
                        .overlay { Image(uiImage: painting).resizable().scaledToFill().modifier(KenBurns()) }
                        .frame(height: 440)
                        .clipped()
                        .overlay {
                            LinearGradient(colors: [.clear, .clear, story.tones.deep.opacity(0.85), story.tones.deep],
                                           startPoint: .top, endPoint: .bottom)
                        }
                        .accessibilityLabel(story.painting?.alt ?? "نگاره‌ای از شاهنامه")
                }
            }
            .ignoresSafeArea(edges: .top)
        }
        .overlay(alignment: .bottom) {
            if let credit = story.painting, painting != nil, let url = URL(string: credit.url) {
                Link(destination: url) {
                    Text(Paintings.creditFa(credit))
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.6))
                        .lineLimit(1)
                }
                .accessibilityLabel("دربارهٔ این نگاره در وب‌سایت موزه")
                .padding(.horizontal, 18)
                .padding(.bottom, 6)
            }
        }
    }

    private var characters: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle("شخصیت‌ها")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(story.characters.compactMap(catalog.hero)) { hero in
                        NavigationLink(value: Route.hero(hero.id)) {
                            VStack(spacing: 6) {
                                Medallion(letter: String(hero.name.prefix(1)), size: 58)
                                Text(hero.name).font(.footnote.weight(.semibold)).foregroundStyle(Color.ink)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private var episodes: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle("درس‌ها")
            if story.episodes.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "book.closed").font(.title2).foregroundStyle(Color.gold)
                    Text("این داستان هنوز درس صوتی ندارد.")
                        .font(.subheadline).foregroundStyle(Color.inkSoft)
                }
                .frame(maxWidth: .infinity)
                .card(padding: 24)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(story.episodes.enumerated()), id: \.element.id) { i, episode in
                        EpisodeRow(number: i + 1, episode: episode, story: story)
                        if i < story.episodes.count - 1 { Divider().padding(.leading, 56) }
                    }
                }
                .card(padding: 6)
            }
        }
    }
}

extension StoryView {
    /// Every rewritten student question in this story, with where her answer starts.
    var questions: [(question: String, episode: Episode, start: Double)] {
        story.episodes.flatMap { ep -> [(question: String, episode: Episode, start: Double)] in
            var t = 0.0
            return ep.clips.compactMap { clip in
                defer { t += clip.duration }
                return clip.question.map { ($0, ep, t) }
            }
        }
    }

    var questionIndex: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle("پرسش‌ها")
            VStack(spacing: 0) {
                ForEach(Array(questions.enumerated()), id: \.offset) { i, q in
                    Button { player.play(q.episode, of: story, from: q.start) } label: {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "questionmark.bubble.fill").foregroundStyle(Color.gold)
                            Text(q.question).foregroundStyle(Color.ink).multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                            Image(systemName: "play.circle").foregroundStyle(Color.gold)
                        }
                        .padding(12)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("پاسخ استاد را پخش می‌کند")
                    if i < questions.count - 1 { Divider() }
                }
            }
            .card(padding: 4)
        }
    }
}

struct SectionTitle: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        HStack(spacing: 8) {
            Shamse().fill(Color.gold).frame(width: 11, height: 11)
            Text(text).font(.title3.weight(.bold)).foregroundStyle(Color.ink)
            Spacer()
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

private struct EpisodeRow: View {
    let number: Int
    let episode: Episode
    let story: Story
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var progress: ProgressStore
    @AppStorage("show.english") private var showEnglish = false

    var body: some View {
        let playing = player.episode == episode
        let done = progress.completed.contains(episode.id)
        let fraction = progress.fraction(of: episode)
        Button {
            if playing { player.toggle() } else { player.play(episode, of: story) }
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(done ? Color.gold : (playing ? Color.vermilion : Color.accentInk.opacity(0.12)))
                    if playing && player.isPlaying {
                        Image(systemName: "waveform").foregroundStyle(.white)
                    } else if done {
                        Image(systemName: "checkmark").font(.footnote.weight(.bold)).foregroundStyle(Color.lapisDeep)
                    } else {
                        Text(number.fa).font(.subheadline.weight(.bold)).foregroundStyle(playing ? .white : Color.accentInk)
                    }
                }
                .frame(width: 36, height: 36)
                VStack(alignment: .leading, spacing: 4) {
                    Text(episode.title).font(.body.weight(.medium)).foregroundStyle(Color.ink)
                        .multilineTextAlignment(.leading)
                    // The first couplet she reads: what the lesson opens with, in the poem's own words.
                    if let opening = episode.verses?.first {
                        Text("«\(opening.first)»").font(.footnote).foregroundStyle(Color.inkSoft).lineLimit(1)
                    }
                    if showEnglish, let en = episode.summaryEn {
                        Text(en)
                            .font(.caption)
                            .foregroundStyle(Color.inkSoft)
                            .lineLimit(2)
                            .environment(\.layoutDirection, .leftToRight)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    HStack(spacing: 8) {
                        Text(Format.minutes(episode.duration)).font(.caption).foregroundStyle(Color.inkSoft)
                        if let count = episode.verses?.count, count > 0 {
                            Text("· \(count.fa) بیت").font(.caption).foregroundStyle(Color.inkSoft)
                        }
                        if fraction > 0 && !done {
                            ProgressView(value: fraction).tint(.vermilion).frame(width: 60)
                        }
                    }
                }
                Spacer()
                Image(systemName: playing && player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                    .font(.title2)
                    .foregroundStyle(Color.gold)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("درس \(number.fa)، \(episode.title)، \(Format.minutes(episode.duration))"
                            + (done ? "، شنیده شده" : fraction > 0 ? "، \(Int(fraction * 100).fa) درصد شنیده شده" : ""))
        .accessibilityHint(playing && player.isPlaying ? "توقف" : "پخش")
        .accessibilityAddTraits(.isButton)
    }
}

/// «برای شنیدن بی‌اینترنت»: keeps the story's audio on the phone.
struct DownloadButton: View {
    let story: Story
    @EnvironmentObject private var downloads: Downloads
    @State private var confirmRemove = false

    var body: some View {
        let state = downloads.state(of: story)
        Button {
            switch state {
            case .none: downloads.download(story)
            case .downloading: downloads.cancel(story)
            case .done: confirmRemove = true
            }
        } label: {
            HStack(spacing: 8) {
                switch state {
                case .none:
                    Image(systemName: "arrow.down.circle")
                    Text("دانلود برای شنیدن بی‌اینترنت")
                case .downloading(let f):
                    ProgressView(value: f).tint(Color.goldLight).frame(width: 60)
                    Text("در حال دانلود… \(Int(f * 100).fa)٪")
                case .done:
                    Image(systemName: "checkmark.circle.fill")
                    Text("روی این دستگاه ذخیره شده")
                }
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Color.goldLight)
            .padding(.horizontal, 14).padding(.vertical, 8)
            .background(.white.opacity(0.1), in: Capsule())
            .overlay(Capsule().strokeBorder(Color.gold.opacity(0.45)))
        }
        .buttonStyle(.plain)
        .accessibilityHint({
            switch state {
            case .none: return "صدای همهٔ درس‌ها را روی گوشی نگه می‌دارد"
            case .downloading: return "برای لغو دانلود بزنید"
            case .done: return "برای حذف از دستگاه بزنید"
            }
        }())
        .confirmationDialog("«\(story.title)» از این دستگاه حذف شود؟", isPresented: $confirmRemove, titleVisibility: .visible) {
            Button("حذف از دستگاه", role: .destructive) { downloads.remove(story) }
        } message: {
            Text("هر وقت خواستید، با اینترنت دوباره قابل شنیدن است.")
        }
    }
}

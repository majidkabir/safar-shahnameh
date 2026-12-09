import SwiftUI

/// The home screen: the Shahnameh as a winding path through three eras.
struct JourneyView: View {
    @EnvironmentObject private var catalog: Catalog
    @EnvironmentObject private var progress: ProgressStore

    var body: some View {
        ScrollViewReader { proxy in
        ScrollView {
            VStack(spacing: 28) {
                if let item = heroItem {
                    HomeHero(story: item.0, episode: item.1).padding(.horizontal, -18)
                    stats
                } else {
                    header.padding(.top, 60)
                }
                if !lectures.isEmpty { lectureShelf.id("shelf") }
                ForEach(catalog.data.eras) { era in
                    VStack(spacing: 18) {
                        EraBanner(era: era, index: catalog.data.eras.firstIndex(of: era) ?? 0)
                        EraPath(stories: catalog.stories(in: era), current: currentStory?.id)
                    }
                    .id(era.id)
                }
                Text("پایان سفر")
                    .font(Fonts.nastaliq(22))
                    .foregroundStyle(Color.inkSoft)
                    .padding(.bottom, 24)
            }
            .padding(.horizontal, 18)
        }
        .firmBottomEdge()
        // The hero painting runs up under the status bar.
        .ignoresSafeArea(edges: .top)
        .background { Color.parchment.ignoresSafeArea(); ManuscriptBackground().ignoresSafeArea() }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            // Screenshot mode: `-screen shelf` and `-screen path` open the home screen scrolled down.
            guard Demo.isOn, let screen = Demo.screen else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                let top = UnitPoint(x: 0.5, y: 0.1)
                if screen == "shelf" { proxy.scrollTo("shelf", anchor: top) }
                if screen == "path", let era = catalog.data.eras.dropFirst().first { proxy.scrollTo(era.id, anchor: top) }
            }
        }
        }
    }

    private var header: some View {
        let lessons = catalog.journey.flatMap(\.episodes)
        let heard = lessons.filter { progress.completed.contains($0.id) }.count
        return VStack(spacing: 6) {
            Text("سفر شاهنامه")
                .font(Fonts.nastaliq(40))
                .foregroundStyle(Color.ink)
                .padding(.top, 8)
                .accessibilityAddTraits(.isHeader)
            Text(Narrator.name.isEmpty ? "هزار سال داستان، با صدای یک راوی" : "با صدای \(Narrator.name)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.inkSoft)
            if !Narrator.title.isEmpty {
                Text(Narrator.title).font(.caption).foregroundStyle(Color.inkSoft)
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 16) {
                    Stat(value: "\(heard.fa) از \(lessons.count.fa)", label: "درس")
                    Divider().frame(height: 28)
                    Stat(value: "\(progress.daysThisWeek.fa) از \(7.fa)", label: "روز این هفته", icon: "sun.max.fill")
                }
                VStack(spacing: 6) {
                    Stat(value: "\(heard.fa) از \(lessons.count.fa)", label: "درس")
                    Stat(value: "\(progress.daysThisWeek.fa) از \(7.fa)", label: "روز این هفته", icon: "sun.max.fill")
                }
            }
            .padding(.top, 10)
            .accessibilityElement(children: .combine)
        }
        .frame(maxWidth: .infinity)
    }

    /// Where the traveller is now: the story of the lesson to hear next.
    private var currentStory: Story? { continueItem?.0 }

    /// The lesson in progress, otherwise the next one not heard yet. Stories without recordings are
    /// passed over, so a new listener starts at the first lesson there is.
    private var continueItem: (Story, Episode)? {
        if let id = progress.lastEpisode, let found = catalog.episode(id),
           !progress.completed.contains(found.1.id) { return found }
        for story in catalog.journey {
            if let episode = story.episodes.first(where: { !progress.completed.contains($0.id) }) { return (story, episode) }
        }
        return nil
    }

    /// What the hero offers: the lesson to hear next, or the first one again when all are heard.
    private var heroItem: (Story, Episode)? {
        continueItem ?? lectures.first.flatMap { story in story.episodes.first.map { (story, $0) } }
    }

    private var stats: some View {
        let lessons = catalog.journey.flatMap(\.episodes)
        let heard = lessons.filter { progress.completed.contains($0.id) }.count
        return HStack(spacing: 16) {
            Stat(value: "\(heard.fa) از \(lessons.count.fa)", label: "درس")
            Divider().frame(height: 28)
            Stat(value: "\(progress.daysThisWeek.fa) از \(7.fa)", label: "روز این هفته", icon: "sun.max.fill")
        }
        .accessibilityElement(children: .combine)
    }

    /// The stories she teaches in these recordings.
    private var lectures: [Story] { catalog.journey.filter { $0.episodes.count > 1 } }

    private var lectureShelf: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle("درس‌گفتارها")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(lectures) { story in
                        NavigationLink(value: Route.story(story.id)) { LectureCard(story: story) }
                            .buttonStyle(.plain)
                            .scrollTransition(.interactive, axis: .horizontal) { content, phase in
                                content.scaleEffect(phase.isIdentity ? 1 : 0.9).opacity(phase.isIdentity ? 1 : 0.7)
                            }
                    }
                }
                .scrollTargetLayout()
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
            }
            .scrollTargetBehavior(.viewAligned)
            .padding(.horizontal, -18)
        }
    }
}

private struct Stat: View {
    let value: String
    let label: String
    var icon: String? = nil

    var body: some View {
        HStack(spacing: 6) {
            if let icon { Image(systemName: icon).foregroundStyle(Color.vermilion) }
            Text(value).font(.headline.monospacedDigit()).foregroundStyle(Color.ink)
            Text(label).font(.subheadline).foregroundStyle(Color.inkSoft)
        }
        .fixedSize()
    }
}

struct ContinueCard: View {
    let story: Story
    let episode: Episode
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var progress: ProgressStore

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let isCurrent = player.episode == episode
        let info = VStack(alignment: .leading, spacing: 4) {
            Text(progress.lastEpisode == nil ? "نخستین درس" : "ادامهٔ سفر").font(.caption.weight(.semibold)).foregroundStyle(Color.vermilion)
            Text(story.title).font(.headline).foregroundStyle(Color.ink)
            Text(episode.title).font(.subheadline).foregroundStyle(Color.inkSoft)
                .lineLimit(typeSize.isAccessibilitySize ? 3 : 1)
            ProgressView(value: progress.fraction(of: episode)).tint(.gold)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("ادامهٔ سفر: \(story.title)، \(episode.title)، \(Int(progress.fraction(of: episode) * 100).fa) درصد")
        let button = Button {
            if isCurrent { player.toggle() } else { player.play(episode, of: story) }
        } label: {
            Image(systemName: isCurrent && player.isPlaying ? "pause.fill" : "play.fill")
                .font(.title2)
                .foregroundStyle(Color.lapisDeep)
                .frame(width: 52, height: 52)
                .background(LinearGradient(colors: [.goldLight, .gold], startPoint: .top, endPoint: .bottom), in: Circle())
        }
        .accessibilityLabel(isCurrent && player.isPlaying ? "توقف" : "پخش")
        Group {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 12) { Medallion(symbol: story.symbol, size: 44); Spacer(minLength: 0); button }
                    info
                }
            } else {
                HStack(spacing: 14) {
                    Medallion(symbol: story.symbol, size: 58)
                    info
                    Spacer(minLength: 0)
                    button
                }
            }
        }
        .card()
    }
}

private struct EraBanner: View {
    let era: Era
    let index: Int

    var body: some View {
        VStack(spacing: 6) {
            Text(["بخش یکم", "بخش دوم", "بخش سوم"][min(index, 2)])
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.goldLight.opacity(0.85))
            Text(era.title)
                .font(Fonts.nastaliq(30))
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.goldLight)
            Text(era.subtitle)
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.8))
        }
        .padding(.vertical, 22)
        .frame(maxWidth: .infinity)
        .background {
            ZStack {
                LinearGradient(colors: [.lapis, .lapisDeep], startPoint: .top, endPoint: .bottom)
                ManuscriptBackground(tint: .goldLight, opacity: 0.12)
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .overlay(GoldFrame())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// Stories of one era on a dotted gold path that swings from side to side.
private struct EraPath: View {
    let stories: [Story]
    let current: String?
    private let rowHeight: CGFloat = 150
    private let node: CGFloat = 78

    var body: some View {
        GeometryReader { geo in
            let pts = points(width: geo.size.width)
            ZStack {
                Canvas { ctx, _ in
                    guard pts.count > 1 else { return }
                    var p = Path()
                    p.move(to: pts[0])
                    for i in 1..<pts.count {
                        let a = pts[i - 1], b = pts[i], midY = (a.y + b.y) / 2
                        p.addCurve(to: b, control1: CGPoint(x: a.x, y: midY), control2: CGPoint(x: b.x, y: midY))
                    }
                    ctx.stroke(p, with: .color(Color.gold.opacity(0.8)),
                               style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [1, 10]))
                }
                ForEach(Array(stories.enumerated()), id: \.element.id) { i, story in
                    NavigationLink(value: Route.story(story.id)) {
                        StoryNode(story: story, size: node, isCurrent: story.id == current)
                    }
                    .buttonStyle(.plain)
                    .position(pts[i])
                }
            }
        }
        .frame(height: CGFloat(stories.count) * rowHeight)
    }

    private func points(width: CGFloat) -> [CGPoint] {
        let xs: [CGFloat] = [0.5, 0.76, 0.5, 0.24]
        return stories.indices.map { CGPoint(x: width * xs[$0 % xs.count], y: rowHeight * (CGFloat($0) + 0.4)) }
    }
}

/// The top of the home screen: the painting of the story you are in, slowly moving, and the lesson
/// to hear next. It is the first thing seen, so it is a picture and one button, nothing else.
private struct HomeHero: View {
    let story: Story
    let episode: Episode
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var progress: ProgressStore

    var body: some View {
        let tones = story.tones
        let isCurrent = player.episode == episode
        let playing = isCurrent && player.isPlaying
        let fraction = progress.fraction(of: episode)
        ZStack(alignment: .bottom) {
            LinearGradient(colors: [tones.mid, tones.deep], startPoint: .top, endPoint: .bottom)
            // The scene fills the upper part and dissolves into the story's colour, where the words sit.
            VStack(spacing: 0) {
                if let painting = Paintings.image(for: story) {
                    Color.clear
                        .overlay { Image(uiImage: painting).resizable().scaledToFill().modifier(KenBurns()) }
                        .clipped()
                        .overlay {
                            LinearGradient(stops: [.init(color: tones.deep.opacity(0.9), location: 0),
                                                   .init(color: tones.deep.opacity(0.6), location: 0.2),
                                                   .init(color: .clear, location: 0.42), .init(color: .clear, location: 0.58),
                                                   .init(color: tones.deep, location: 1)], startPoint: .top, endPoint: .bottom)
                        }
                        .frame(height: 410)
                        .accessibilityHidden(true)
                } else {
                    Medallion(symbol: story.symbol, size: 150).frame(height: 410)
                }
                Spacer(minLength: 0)
            }
            VStack(spacing: 0) {
                VStack(spacing: 0) {
                    Text("سفر شاهنامه").font(Fonts.nastaliq(30)).foregroundStyle(.white)
                    if !Narrator.name.isEmpty {
                        Text("با صدای \(Narrator.name)").font(.footnote.weight(.semibold)).foregroundStyle(.white.opacity(0.9))
                    }
                }
                .shadow(color: .black.opacity(0.65), radius: 8, y: 1)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                VStack(spacing: 6) {
                    Text(progress.lastEpisode == nil ? "نخستین درس" : "ادامهٔ سفر")
                        .font(.caption.weight(.bold)).foregroundStyle(tones.glow)
                        .shadow(color: .black.opacity(0.7), radius: 6, y: 1)
                    Text(story.title).font(Fonts.nastaliq(40)).foregroundStyle(tones.glow)
                        .lineLimit(1).minimumScaleFactor(0.6)
                    Text(episode.title).font(.headline).foregroundStyle(.white)
                        .lineLimit(2).multilineTextAlignment(.center)
                    Button {
                        if isCurrent { player.toggle() } else { player.play(episode, of: story) }
                    } label: {
                        Label(playing ? "توقف" : fraction > 0.02
                                ? "ادامه · \(Format.minutes(episode.duration * (1 - fraction))) مانده"
                                : "بشنوید · \(Format.minutes(episode.duration))",
                              systemImage: playing ? "pause.fill" : "play.fill")
                    }
                    .buttonStyle(GoldButtonStyle())
                    .padding(.top, 10)
                    if fraction > 0.02 {
                        ProgressView(value: fraction).tint(tones.glow).frame(width: 170).padding(.top, 6)
                            .accessibilityHidden(true)
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 62)
            .padding(.bottom, 26)
        }
        .frame(height: 548)
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 36, bottomTrailingRadius: 36, style: .continuous))
        .shadow(color: .black.opacity(0.28), radius: 18, y: 8)
    }
}

/// One taught story on the home shelf: its painting in a Persian arch, in the story's colours.
private struct LectureCard: View {
    let story: Story
    @EnvironmentObject private var progress: ProgressStore

    /// Nastaliq runs wide: a long title keeps its first name on the card («کیخسرو و کین سیاوش» → «کیخسرو»).
    private var shortTitle: String {
        guard story.title.count > 13, let cut = story.title.range(of: " و ") else { return story.title }
        return String(story.title[..<cut.lowerBound])
    }

    var body: some View {
        let tones = story.tones
        let fraction = progress.fraction(of: story)
        ZStack(alignment: .bottom) {
            LinearGradient(colors: [tones.mid, tones.deep], startPoint: .top, endPoint: .bottom)
            VStack(spacing: 0) {
                if let painting = Paintings.image(for: story) {
                    Color.clear.overlay { Image(uiImage: painting).resizable().scaledToFill() }.clipped()
                        .overlay {
                            LinearGradient(stops: [.init(color: .clear, location: 0.6), .init(color: tones.deep, location: 1)],
                                           startPoint: .top, endPoint: .bottom)
                        }
                        .frame(height: 216)
                } else {
                    Medallion(symbol: story.symbol, size: 84).frame(height: 216)
                }
                Spacer(minLength: 0)
            }
            VStack(spacing: 2) {
                Text(shortTitle).font(Fonts.nastaliq(24)).foregroundStyle(tones.glow)
                    .lineLimit(1).minimumScaleFactor(0.6)
                Text("\(story.episodes.count.fa) درس · \(Format.minutes(story.duration))")
                    .font(.caption.weight(.medium)).foregroundStyle(.white.opacity(0.85))
                    .lineLimit(1).minimumScaleFactor(0.8)
                ProgressView(value: fraction).tint(tones.glow).frame(width: 110).padding(.top, 6)
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 18)
        }
        .frame(width: 200, height: 296)
        .clipShape(PersianArch())
        .overlay { PersianArch().stroke(tones.glow.opacity(0.85), lineWidth: 1).padding(6) }
        .shadow(color: .black.opacity(0.24), radius: 10, y: 6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(story.title)، \(story.episodes.count.fa) درس، \(Format.minutes(story.duration))، \(Int(fraction * 100).fa) درصد شنیده شده")
    }
}

private struct StoryNode: View {
    let story: Story
    let size: CGFloat
    let isCurrent: Bool
    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = false

    var body: some View {
        let fraction = progress.fraction(of: story)
        let done = progress.isDone(story)
        ZStack {
            if isCurrent {
                Circle()
                    .stroke(Color.vermilion.opacity(0.7), lineWidth: 3)
                    .frame(width: size + 24, height: size + 24)
                    .opacity(pulse ? 1 : 0)
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.4), value: pulse)
            }
            Circle().stroke(Color.line, lineWidth: 5).frame(width: size + 12, height: size + 12)
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(done ? Color.gold : Color.vermilion, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .frame(width: size + 12, height: size + 12)
            Medallion(symbol: story.symbol, image: Paintings.thumb(for: story), size: size, done: done)
        }
        .frame(width: size + 12, height: size + 12)
        // Stories she teaches in the recordings carry a headphone mark.
        .overlay(alignment: .bottomTrailing) {
            if !story.episodes.isEmpty {
                Image(systemName: "headphones")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.lapisDeep)
                    .frame(width: 26, height: 26)
                    .background(LinearGradient(colors: [.goldLight, .gold], startPoint: .top, endPoint: .bottom), in: Circle())
                    .overlay(Circle().strokeBorder(Color.card, lineWidth: 2))
            }
        }
        .overlay(alignment: .top) {
            Text(story.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.ink)
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(Color.card, in: Capsule())
                .overlay(Capsule().strokeBorder(isCurrent ? Color.vermilion : Color.line))
                .fixedSize()
                .offset(y: size + 20)
        }
        .onAppear { if isCurrent { pulse = true } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(story.episodes.isEmpty ? "\(story.title)، بدون درس صوتی"
                            : "\(story.title)، \(story.episodes.count.fa) درس، \(Int(fraction * 100).fa) درصد شنیده شده")
    }
}

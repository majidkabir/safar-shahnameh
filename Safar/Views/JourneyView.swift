import SwiftUI

/// The home screen: the Shahnameh as a winding path through three eras.
struct JourneyView: View {
    @EnvironmentObject private var catalog: Catalog
    @EnvironmentObject private var progress: ProgressStore

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                header
                if let item = continueItem { ContinueCard(story: item.0, episode: item.1) }
                if !lectures.isEmpty { lectureShelf }
                ForEach(catalog.data.eras) { era in
                    VStack(spacing: 18) {
                        EraBanner(era: era, index: catalog.data.eras.firstIndex(of: era) ?? 0)
                        EraPath(stories: catalog.stories(in: era), current: currentStory?.id)
                    }
                }
                Text("پایان سفر")
                    .font(Fonts.nastaliq(22))
                    .foregroundStyle(Color.inkSoft)
                    .padding(.bottom, 24)
            }
            .padding(.horizontal, 18)
        }
        .firmBottomEdge()
        .background { Color.parchment.ignoresSafeArea(); ManuscriptBackground().ignoresSafeArea() }
        .toolbar(.hidden, for: .navigationBar)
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

    /// The stories she teaches in these recordings.
    private var lectures: [Story] { catalog.journey.filter { $0.episodes.count > 1 } }

    private var lectureShelf: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle("درس‌گفتارها")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(lectures) { story in
                        NavigationLink(value: Route.story(story.id)) { LectureCard(story: story) }
                            .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 18)
            }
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

/// One taught story on the home shelf: its painting, how much there is to hear, how far you are.
private struct LectureCard: View {
    let story: Story
    @EnvironmentObject private var progress: ProgressStore

    var body: some View {
        let fraction = progress.fraction(of: story)
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                LinearGradient(colors: [.lapis, .lapisDeep], startPoint: .top, endPoint: .bottom)
                if let painting = Paintings.image(for: story) {
                    Image(uiImage: painting).resizable().scaledToFill()
                } else {
                    Medallion(symbol: story.symbol, size: 64)
                }
            }
            .frame(width: 168, height: 118)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            Text(story.title).font(.headline).foregroundStyle(Color.ink).lineLimit(1)
            Text("\(story.episodes.count.fa) درس · \(Format.minutes(story.duration))")
                .font(.caption).foregroundStyle(Color.inkSoft).lineLimit(1)
            ProgressView(value: fraction).tint(progress.isDone(story) ? .gold : .vermilion)
        }
        .frame(width: 168, alignment: .leading)
        .card(padding: 10)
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
            Medallion(symbol: story.symbol, image: Paintings.image(for: story), size: size, done: done)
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

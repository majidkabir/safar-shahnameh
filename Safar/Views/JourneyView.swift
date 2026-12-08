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
        let stories = catalog.journey
        let done = stories.filter(progress.isDone).count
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
                    Stat(value: "\(done.fa) از \(stories.count.fa)", label: "داستان")
                    Divider().frame(height: 28)
                    Stat(value: "\(progress.daysThisWeek.fa) از \(7.fa)", label: "روز این هفته", icon: "sun.max.fill")
                }
                VStack(spacing: 6) {
                    Stat(value: "\(done.fa) از \(stories.count.fa)", label: "داستان")
                    Stat(value: "\(progress.daysThisWeek.fa) از \(7.fa)", label: "روز این هفته", icon: "sun.max.fill")
                }
            }
            .padding(.top, 10)
            .accessibilityElement(children: .combine)
        }
        .frame(maxWidth: .infinity)
    }

    /// The first story not finished yet: where the traveller is now.
    private var currentStory: Story? { catalog.journey.first { !progress.isDone($0) } }

    private var continueItem: (Story, Episode)? {
        if let id = progress.lastEpisode, let found = catalog.episode(id),
           !progress.completed.contains(found.1.id) { return found }
        guard let story = currentStory, let episode = progress.nextEpisode(in: story) else { return nil }
        return (story, episode)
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
            Text("ادامهٔ سفر").font(.caption.weight(.semibold)).foregroundStyle(Color.vermilion)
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
        .accessibilityLabel("\(story.title)، \(Int(fraction * 100).fa) درصد شنیده شده")
    }
}

import SwiftUI

/// iOS 26+: the mini player lives in the tab bar's accessory slot (like Music and Podcasts), so it never
/// covers content, and the tab bar shrinks while scrolling.
struct PlayerAccessory: ViewModifier {
    @EnvironmentObject private var player: Player
    var open: () -> Void

    func body(content: Content) -> some View {
        if #available(iOS 26.1, *) {
            content
                .tabViewBottomAccessory(isEnabled: player.episode != nil) { AccessoryMiniPlayer(open: open) }
                .tabBarMinimizeBehavior(.onScrollDown)
        } else {
            content
        }
    }
}

/// Before iOS 26.1: the floating bar above the tab bar.
struct LegacyMiniPlayerInset: ViewModifier {
    var open: () -> Void

    func body(content: Content) -> some View {
        if #available(iOS 26.1, *) {
            content
        } else {
            content.safeAreaInset(edge: .bottom) { MiniPlayer(open: open) }
        }
    }
}

@available(iOS 26.1, *)
private struct AccessoryMiniPlayer: View {
    @EnvironmentObject private var player: Player
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement
    @Environment(\.dynamicTypeSize) private var typeSize
    var open: () -> Void

    var body: some View {
        if let episode = player.episode, let story = player.story {
            // The accessory has a fixed height: one line at large text sizes, like Music and Podcasts.
            let compact = placement == .inline || typeSize.isAccessibilitySize
            HStack(spacing: 10) {
                Medallion(symbol: story.symbol, image: Paintings.thumb(for: story), size: compact ? 26 : 32)
                VStack(alignment: .leading, spacing: 0) {
                    Text(episode.title).font(.subheadline.weight(.semibold)).foregroundStyle(Color.ink).lineLimit(1)
                    if !compact {
                        Text(story.title).font(.caption).foregroundStyle(Color.inkSoft).lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
                if !compact {
                    Button { player.skip(by: -15) } label: {
                        Image(systemName: "gobackward.15").font(.body.weight(.semibold))
                    }
                    .accessibilityLabel("۱۵ ثانیه عقب")
                }
                Button { player.toggle() } label: {
                    Image(systemName: player.isPlaying ? "pause.fill" : "play.fill").font(.title3)
                        .frame(width: 30)
                }
                .accessibilityLabel(player.isPlaying ? "توقف" : "پخش")
            }
            .foregroundStyle(Color.accentInk)
            .padding(.horizontal, 14)
            .contentShape(Rectangle())
            .onTapGesture(perform: open)
            .accessibilityElement(children: .contain)
            .accessibilityLabel("در حال پخش: \(episode.title)، \(story.title)")
            .accessibilityAction(named: "باز کردن پخش‌کننده", open)
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        }
    }
}

/// Bar above the tab bar while something is loaded (before iOS 26.1).
struct MiniPlayer: View {
    @EnvironmentObject private var player: Player
    var open: () -> Void

    var body: some View {
        if let episode = player.episode, let story = player.story {
            HStack(spacing: 12) {
                Medallion(symbol: story.symbol, size: 42)
                VStack(alignment: .leading, spacing: 2) {
                    Text(episode.title).font(.subheadline.weight(.semibold)).foregroundStyle(.white).lineLimit(1)
                    Text(story.title).font(.caption).foregroundStyle(Color.goldLight.opacity(0.85)).lineLimit(1)
                }
                Spacer(minLength: 0)
                Button { player.skip(by: -15) } label: {
                    Image(systemName: "gobackward.15").font(.title3)
                }
                .accessibilityLabel("۱۵ ثانیه عقب")
                Button { player.toggle() } label: {
                    Image(systemName: player.isPlaying ? "pause.fill" : "play.fill").font(.title2)
                        .frame(width: 36)
                }
                .accessibilityLabel(player.isPlaying ? "توقف" : "پخش")
            }
            .foregroundStyle(Color.goldLight)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background {
                ZStack(alignment: .bottomLeading) {
                    RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.lapisDeep)
                    GeometryReader { geo in
                        Capsule().fill(Color.gold)
                            .frame(width: geo.size.width * player.progress, height: 3)
                            .frame(maxHeight: .infinity, alignment: .bottom)
                    }
                    .padding(.horizontal, 14)
                }
            }
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.gold.opacity(0.5)))
            .shadow(color: .black.opacity(0.2), radius: 10, y: 4)
            .padding(.horizontal, 10)
            .padding(.bottom, 4)
            .contentShape(Rectangle())
            .onTapGesture(perform: open)
        }
    }
}

struct NowPlayingView: View {
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var catalog: Catalog
    @EnvironmentObject private var router: Router
    @AppStorage("show.english") private var showEnglish = false
    @State private var scrub: Double?

    var body: some View {
        ZStack {
            Atmosphere(tones: player.story?.tones ?? .lapis)
            if let episode = player.episode, let story = player.story {
                let verses = episode.verses ?? []
                VStack(spacing: 0) {
                    band(story: story, episode: episode, tall: verses.isEmpty)
                VStack(spacing: 14) {
                    if !verses.isEmpty {
                        VerseStage(verses: verses, current: player.verseIndex, glow: story.tones.glow) {
                            player.seek(to: $0.t, autoplay: true)
                        }
                    }
                    if showEnglish, let en = episode.summaryEn {
                        Text(en).font(.footnote).foregroundStyle(.white.opacity(0.65)).lineLimit(3)
                            .multilineTextAlignment(.center)
                            .environment(\.layoutDirection, .leftToRight)
                    }
                    if let question = player.question {
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "questionmark.bubble.fill").foregroundStyle(Color.gold)
                            Text(question).foregroundStyle(.white)
                        }
                        .font(.subheadline)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                    }
                    if !player.refs.isEmpty { links }

                    VStack(spacing: 4) {
                        Slider(value: Binding(get: { scrub ?? player.position },
                                              set: { scrub = $0 }),
                               in: 0...max(player.duration, 1),
                               onEditingChanged: { editing in
                                   if !editing, let s = scrub { player.seek(to: s); scrub = nil }
                               })
                        .tint(.gold)
                        .accessibilityLabel("جایگاه پخش")
                        .accessibilityValue("\(Format.clock(player.position)) از \(Format.clock(player.duration))")
                        HStack {
                            Text(Format.clock(scrub ?? player.position))
                            Spacer()
                            Text("−" + Format.clock(player.duration - (scrub ?? player.position)))
                        }
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.white.opacity(0.7))
                    }

                    HStack(spacing: 44) {
                        Button { player.skip(by: -15) } label: {
                            Image(systemName: "gobackward.15").font(.system(size: 30)).flipsForRightToLeftLayoutDirection(false)
                        }
                            .accessibilityLabel("۱۵ ثانیه عقب")
                        Button { player.toggle() } label: {
                            Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 34))
                                .foregroundStyle(Color.lapisDeep)
                                .frame(width: 82, height: 82)
                                .background(LinearGradient(colors: [.goldLight, .gold], startPoint: .top, endPoint: .bottom), in: Circle())
                        }
                        .accessibilityLabel(player.isPlaying ? "توقف" : "پخش")
                        Button { player.skip(by: 15) } label: {
                            Image(systemName: "goforward.15").font(.system(size: 30)).flipsForRightToLeftLayoutDirection(false)
                        }
                            .accessibilityLabel("۱۵ ثانیه جلو")
                    }
                    .foregroundStyle(Color.goldLight)

                    HStack {
                        speedMenu
                        Spacer()
                        sleepMenu
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.goldLight)

                    if let finished = player.finishedStory {
                        HStack(spacing: 10) {
                            ZStack {
                                Shamse().fill(Color.vermilion)
                                Image(systemName: "checkmark").font(.footnote.weight(.bold)).foregroundStyle(Color.goldLight)
                            }
                            .frame(width: 36, height: 36)
                            Text("مُهر «\(finished.title)»: این داستان را به پایان بردی.")
                                .font(.footnote.weight(.semibold)).foregroundStyle(Color.goldLight)
                        }
                        .sensoryFeedback(.success, trigger: finished.id)
                        .accessibilityElement(children: .combine)
                    }
                    if let up = player.upNext {
                        Button { player.play(up) } label: {
                            Label("داستان بعد: \(up.title)", systemImage: "arrow.left.circle.fill")
                        }
                        .buttonStyle(GoldButtonStyle())
                    } else if let next = player.nextEpisode {
                        Text("درس بعد: \(next.title)")
                            .font(.footnote)
                            .foregroundStyle(.white.opacity(0.6))
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 6)
                .padding(.bottom, 10)
                }
            }
        }
        .environment(\.colorScheme, .dark)
        .sensoryFeedback(.impact(weight: .light), trigger: player.isPlaying)
    }

    /// The top of the player: the story's painting, slowly moving and fading into the story's
    /// colours, with the lesson's title on it. Taller when the lesson has no verses to show.
    private func band(story: Story, episode: Episode, tall: Bool) -> some View {
        ZStack(alignment: .bottom) {
            if let painting = Paintings.image(for: story) {
                Color.clear
                    .overlay { Image(uiImage: painting).resizable().scaledToFill().modifier(KenBurns()) }
                    .clipped()
                    .mask(LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.48),
                                                 .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
                    .accessibilityLabel(story.painting?.alt ?? "نگاره‌ای از شاهنامه")
            } else {
                Medallion(symbol: story.symbol, size: tall ? 160 : 96).padding(.bottom, 104)
            }
            VStack(spacing: 4) {
                Text(episode.title).font(.title3.weight(.bold)).foregroundStyle(.white)
                    .lineLimit(2).multilineTextAlignment(.center)
                Text(place(of: episode, in: story)).font(.footnote.weight(.semibold)).foregroundStyle(story.tones.glow)
                    .lineLimit(1)
                if !Narrator.name.isEmpty {
                    Text("با صدای \(Narrator.name)").font(.caption).foregroundStyle(.white.opacity(0.7)).lineLimit(1)
                }
            }
            .shadow(color: .black.opacity(0.6), radius: 8, y: 1)
            .padding(.horizontal, 24)
            .padding(.bottom, 4)
            .accessibilityElement(children: .combine)
        }
        .frame(height: tall ? nil : 250)
        .frame(maxHeight: tall ? .infinity : nil)
        .ignoresSafeArea(edges: .top)
    }

    /// «سیاوش · درس ۳ از ۱۹»
    private func place(of episode: Episode, in story: Story) -> String {
        guard let i = story.episodes.firstIndex(of: episode), story.episodes.count > 1 else { return story.title }
        return "\(story.title) · درس \((i + 1).fa) از \(story.episodes.count.fa)"
    }

    /// «پیوندها»: the other stories she connects to in this clip.
    private var links: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("پیوندها").font(.caption.weight(.semibold)).foregroundStyle(Color.goldLight.opacity(0.8))
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(player.refs, id: \.self) { id in
                        if let story = catalog.story(id) {
                            Button { router.pending = .story(id) } label: {
                                Label(story.title, systemImage: "link")
                                    .font(.footnote.weight(.semibold))
                                    .padding(.horizontal, 12).padding(.vertical, 7)
                                    .background(.white.opacity(0.1), in: Capsule())
                                    .overlay(Capsule().strokeBorder(Color.gold.opacity(0.5)))
                            }
                            .foregroundStyle(Color.goldLight)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var speedMenu: some View {
        Menu {
            ForEach(Player.speeds, id: \.self) { s in
                Button { player.setRate(s) } label: {
                    if s == player.rate { Label(speedText(s), systemImage: "checkmark") } else { Text(speedText(s)) }
                }
            }
        } label: {
            Label(speedText(player.rate), systemImage: "gauge.with.dots.needle.50percent")
                .padding(.horizontal, 14).padding(.vertical, 8)
                .glassChip()
        }
    }

    private var sleepMenu: some View {
        Menu {
            Button("پایان همین درس") { player.sleepAtEndOfEpisode() }
            ForEach([15, 30, 45, 60], id: \.self) { m in
                Button("\(m.fa) دقیقه") { player.sleep(minutes: m) }
            }
            if player.sleepAt != nil || player.sleepAtEnd {
                Button("خاموش", role: .destructive) { player.sleep(minutes: nil) }
            }
        } label: {
            Group {
                if let at = player.sleepAt {
                    Label { Text(at, style: .timer) } icon: { Image(systemName: "moon.zzz.fill") }
                } else if player.sleepAtEnd {
                    Label("پایان درس", systemImage: "moon.zzz.fill")
                } else {
                    Label("زمان‌سنج خواب", systemImage: "moon.zzz")
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 8)
            .glassChip()
        }
    }

    private func speedText(_ s: Float) -> String {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "fa_IR")
        f.maximumFractionDigits = 2
        return "\(f.string(from: NSNumber(value: s)) ?? "\(s)")×"
    }
}

extension Player {
    /// The couplet she is reading now: the last one whose time has come.
    var verseIndex: Int? {
        guard let verses = episode?.verses, !verses.isEmpty else { return nil }
        return verses.lastIndex { $0.t <= position }
    }
}

/// The couplets she reads in this lesson, lit one at a time as she reaches them, like a book held
/// open beside the teacher, in the story's own light. Timing is estimated, so each couplet lights a little early rather than late.
private struct VerseStage: View {
    let verses: [EpisodeVerse]
    let current: Int?
    var glow: Color = .goldLight
    let seek: (EpisodeVerse) -> Void
    @AppStorage("verse.naskh") private var naskh = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 6) {
            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 22) {
                        ForEach(Array(verses.enumerated()), id: \.offset) { i, verse in
                            Button { seek(verse) } label: {
                                // Set as calligraphers set a couplet: the first half-line to the right,
                                // the second stepped down to the left.
                                VStack(spacing: naskh ? 6 : 0) {
                                    Text(verse.first).multilineTextAlignment(.leading)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    Text(verse.second).multilineTextAlignment(.trailing)
                                        .frame(maxWidth: .infinity, alignment: .trailing)
                                }
                                .font(naskh ? Fonts.naskhVerse(compact: true) : Fonts.nastaliq(22))
                                .foregroundStyle(i == current ? glow : .white)
                                .opacity(i == current ? 1 : (i < (current ?? -1) ? 0.3 : 0.5))
                                .shadow(color: i == current ? glow.opacity(0.55) : .clear, radius: 14)
                                .padding(.horizontal, 10)
                                .frame(maxWidth: .infinity)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .id(i)
                            .accessibilityLabel("\(verse.first)، \(verse.second)")
                            .accessibilityHint("پخش از همین بیت")
                            .accessibilityAddTraits(i == current ? .isSelected : [])
                        }
                    }
                    .padding(.vertical, 60)
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.35), value: current)
                }
                .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.14),
                                             .init(color: .black, location: 0.86), .init(color: .clear, location: 1)],
                                     startPoint: .top, endPoint: .bottom))
                .onAppear { if let current { proxy.scrollTo(current, anchor: .center) } }
                .onChange(of: current) { _, now in
                    guard let now else { return }
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.5)) { proxy.scrollTo(now, anchor: .center) }
                }
            }
            Text("بیت‌های این درس · با لمس هر بیت، از همان‌جا بشنوید")
                .font(.caption2).foregroundStyle(.white.opacity(0.45))
        }
        .frame(minHeight: 140, maxHeight: .infinity)
    }
}

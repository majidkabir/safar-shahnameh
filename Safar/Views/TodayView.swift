import SwiftUI

/// A Shahnameh couplet on a gilded card. Also rendered as the share picture.
struct VerseCard: View {
    let verse: Verse
    var compact = false
    var forSharing = false
    /// Nastaliq is beautiful but hard for some readers; Naskh is one switch away.
    @AppStorage("verse.naskh") private var naskh = false

    private func verseFont(_ size: CGFloat) -> Font {
        naskh ? Fonts.naskhVerse(compact: compact) : Fonts.nastaliq(size)
    }

    var body: some View {
        VStack(spacing: compact ? 10 : 22) {
            if !compact {
                // The year's journey through the poem: «بیت روز · ۲۶۲ از ۳۶۵».
                Text("بیت روز · \(Catalog.persianDayOfYear(.now).fa) از \(365.fa)")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.goldLight.opacity(0.9))
            }
            Text(verse.first)
                .font(verseFont(compact ? 22 : 30))
            OrnamentDivider().frame(width: compact ? 120 : 160)
            Text(verse.second)
                .font(verseFont(compact ? 22 : 30))
            if !compact || forSharing {
                Text("فردوسی")
                    .font(.footnote)
                    .foregroundStyle(Color.goldLight.opacity(0.8))
            }
            if forSharing {
                Text("سفر شاهنامه")
                    .font(Fonts.nastaliq(20))
                    .foregroundStyle(Color.goldLight.opacity(0.85))
                    .padding(.top, 6)
                if !Narrator.name.isEmpty {
                    Text("با صدای \(Narrator.name)، \(Narrator.title)")
                        .font(.caption)
                        .foregroundStyle(Color.goldLight.opacity(0.8))
                }
                if let site = Catalog.shared.siteURL {
                    Text(site.host() ?? site.absoluteString)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.goldLight.opacity(0.8))
                        .environment(\.layoutDirection, .leftToRight)
                }
            }
        }
        .foregroundStyle(.white)
        .multilineTextAlignment(.center)
        .padding(.horizontal, 24)
        .padding(.vertical, compact ? 26 : 42)
        .frame(maxWidth: .infinity)
        .background {
            ZStack {
                // The verse wears the colours of the story it comes from.
                LinearGradient(colors: [Tones.of(id: verse.story).mid, Tones.of(id: verse.story).deep],
                               startPoint: .top, endPoint: .bottom)
                ManuscriptBackground(tint: .goldLight, opacity: 0.12)
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .overlay(GoldFrame())
        .accessibilityElement(children: .combine)
    }
}

struct TodayView: View {
    @EnvironmentObject private var catalog: Catalog
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var player: Player
    @State private var shareImage: Image?
    @State private var notify = DailyVerse.isOn
    @AppStorage("verse.naskh") private var naskh = false
    @AppStorage("show.english") private var showEnglish = false
    @EnvironmentObject private var downloads: Downloads
    @State private var confirmClear = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 4) {
                    Text("امروز").font(Fonts.nastaliq(36)).foregroundStyle(Color.ink).accessibilityAddTraits(.isHeader)
                    Text(Format.persianDate()).font(.subheadline).foregroundStyle(Color.inkSoft)
                }
                .padding(.top, 8)

                if let verse = catalog.verseOfDay() {
                    VerseCard(verse: verse)
                    actions(for: verse)
                }

                streak
                if let asides = catalog.asidesStory { AsidesShelf(story: asides) }
                if let url = catalog.classURL { ClassCard(url: url) }
                SectionTitle("تنظیمات").padding(.top, 6)
                reminder
                setting("بیت‌ها با خط نسخ", detail: "نستعلیق زیباست؛ نسخ برای بعضی خواناتر است.", isOn: $naskh)
                setting("خلاصهٔ انگلیسی درس‌ها", detail: "یک جملهٔ انگلیسی زیر نام هر درس، برای کسانی که فارسی‌شان ضعیف‌تر است.",
                        isOn: $showEnglish)
                storage
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 30)
        }
        .firmBottomEdge()
        .background { Color.parchment.ignoresSafeArea(); ManuscriptBackground().ignoresSafeArea() }
        .toolbar(.hidden, for: .navigationBar)
        .task { renderShareImage() }
    }

    @ViewBuilder
    private func actions(for verse: Verse) -> some View {
        HStack(spacing: 12) {
            if let shareImage {
                ShareLink(item: shareImage,
                          message: Text("\(verse.first)\n\(verse.second)\n— فردوسی" + (catalog.siteURL.map { "\n\($0.absoluteString)" } ?? "")),
                          preview: SharePreview("بیت روز", image: shareImage)) {
                    Label("هم‌رسانی", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(GoldButtonStyle())
            }
            if let id = verse.story, let story = catalog.story(id) {
                NavigationLink(value: Route.story(id)) {
                    Label(story.title, systemImage: "book.fill")
                        .font(.headline)
                        .foregroundStyle(Color.accentInk)
                        .padding(.vertical, 13)
                        .frame(maxWidth: .infinity)
                        .background(Color.card, in: Capsule())
                        .overlay(Capsule().strokeBorder(Color.gold))
                }
            }
        }
    }

    /// Calm, weekly: how many of the last seven days had some listening. No chains to break.
    private var streak: some View {
        let days = progress.daysThisWeek
        return VStack(alignment: .leading, spacing: 10) {
            Text(days > 0 ? "این هفته \(days.fa) روز با شاهنامه" : "این هفته هنوز سفری نکرده‌ای")
                .font(.headline).foregroundStyle(Color.ink)
            HStack(spacing: 8) {
                ForEach(0..<7, id: \.self) { i in
                    Shamse()
                        .fill(i < days ? Color.gold : Color.line)
                        .frame(width: 18, height: 18)
                }
            }
            Text("هر قدم، هر قدر کوچک، بخشی از سفر است.")
                .font(.footnote).foregroundStyle(Color.inkSoft)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .accessibilityElement(children: .combine)
    }

    private func setting(_ title: String, detail: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline).foregroundStyle(Color.ink)
                Text(detail).font(.footnote).foregroundStyle(Color.inkSoft)
            }
        }
        .tint(.gold)
        .card()
    }

    /// Downloaded audio: how much space it takes, and a way to free it.
    private var storage: some View {
        let bytes = downloads.bytesOnDisk
        return VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("صدای ذخیره‌شده روی دستگاه").font(.headline).foregroundStyle(Color.ink)
                Text(bytes > 0 ? bytes.faBytes : "هنوز چیزی دانلود نشده. با دانلود، بی‌اینترنت هم می‌شنوید.")
                    .font(.footnote).foregroundStyle(Color.inkSoft)
            }
            .accessibilityElement(children: .combine)
            HStack(spacing: 10) {
                if downloads.isDownloadingAll {
                    Button { downloads.cancelAll() } label: {
                        Label("در حال دانلود… لغو", systemImage: "stop.circle")
                    }
                } else {
                    Button { downloads.downloadAll(catalog.journey) } label: {
                        Label("دانلود همهٔ داستان‌ها", systemImage: "arrow.down.circle")
                    }
                }
                Spacer(minLength: 0)
                if bytes > 0 {
                    Button("حذف همه", role: .destructive) { confirmClear = true }
                }
            }
            .font(.subheadline.weight(.semibold))
            .tint(Color.accentInk)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .confirmationDialog("همهٔ صداهای دانلودشده حذف شود؟", isPresented: $confirmClear, titleVisibility: .visible) {
            Button("حذف همه", role: .destructive) { downloads.removeAll() }
        }
    }

    private var reminder: some View {
        Toggle(isOn: $notify) {
            VStack(alignment: .leading, spacing: 3) {
                Text("بیت روز هر بامداد").font(.headline).foregroundStyle(Color.ink)
                Text("ساعت \(DailyVerse.hour.fa) صبح یک بیت از شاهنامه برایت می‌فرستیم.")
                    .font(.footnote).foregroundStyle(Color.inkSoft)
            }
        }
        .tint(.gold)
        .card()
        .onChange(of: notify) { _, on in
            Task {
                if on { notify = await DailyVerse.enable() } else { DailyVerse.disable() }
            }
        }
    }

    private func renderShareImage() {
        guard let verse = catalog.verseOfDay() else { return }
        let renderer = ImageRenderer(content:
            VerseCard(verse: verse, forSharing: true)
                .frame(width: 360, height: 450)
                .background(Tones.of(id: verse.story).deep)
                .environment(\.layoutDirection, .rightToLeft))
        renderer.scale = 3
        if let ui = renderer.uiImage { shareImage = Image(uiImage: ui) }
    }
}

/// «غزل‌خوانی و نکته‌ها»: the poems she reads in class beside the Shahnameh, and her literary notes.
private struct AsidesShelf: View {
    let story: Story
    @EnvironmentObject private var player: Player

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle("غزل‌خوانی و نکته‌ها")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(story.episodes) { episode in
                        Button { player.play(episode, of: story) } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                Image(systemName: "quote.opening").font(.title3).foregroundStyle(Color.gold)
                                Text(episode.title).font(.subheadline.weight(.semibold)).foregroundStyle(Color.ink)
                                    .lineLimit(3).multilineTextAlignment(.leading)
                                Spacer(minLength: 0)
                                Label(Format.minutes(episode.duration), systemImage: "play.fill")
                                    .font(.caption).foregroundStyle(Color.inkSoft)
                            }
                            .frame(width: 170, height: 130, alignment: .topLeading)
                            .card(padding: 12)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

/// Link to her live classes; ?ref=app counts sign-ups without tracking anyone.
private struct ClassCard: View {
    let url: URL

    var body: some View {
        Link(destination: url) {
            HStack(spacing: 14) {
                ZStack {
                    Shamse().fill(Color.turquoise.opacity(0.15))
                    Image(systemName: "person.wave.2.fill").font(.title3).foregroundStyle(Color.turquoise)
                }
                .frame(width: 54, height: 54)
                VStack(alignment: .leading, spacing: 3) {
                    Text("کلاس زنده با استاد").font(.headline).foregroundStyle(Color.ink)
                    Text("شاهنامه را در کلاس آنلاین او، با پرسش و پاسخ، بخوانید.")
                        .font(.footnote).foregroundStyle(Color.inkSoft)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.left").foregroundStyle(Color.inkSoft)
            }
            .card()
        }
    }
}

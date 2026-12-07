import SwiftUI

/// A Shahnameh couplet on a gilded card. Also rendered as the share picture.
struct VerseCard: View {
    let verse: Verse
    var compact = false
    var forSharing = false

    var body: some View {
        VStack(spacing: compact ? 10 : 22) {
            if !compact {
                Text("بیت روز")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.goldLight.opacity(0.9))
            }
            Text(verse.first)
                .font(Fonts.nastaliq(compact ? 22 : 30))
            OrnamentDivider().frame(width: compact ? 120 : 160)
            Text(verse.second)
                .font(Fonts.nastaliq(compact ? 22 : 30))
            if !compact || forSharing {
                Text("فردوسی")
                    .font(.footnote)
                    .foregroundStyle(Color.goldLight.opacity(0.8))
            }
            if forSharing {
                Text("سفر شاهنامه")
                    .font(Fonts.nastaliq(16))
                    .foregroundStyle(Color.goldLight.opacity(0.85))
                    .padding(.top, 6)
            }
        }
        .foregroundStyle(.white)
        .multilineTextAlignment(.center)
        .minimumScaleFactor(0.6)
        .padding(.horizontal, 24)
        .padding(.vertical, compact ? 26 : 42)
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
    }
}

struct TodayView: View {
    @EnvironmentObject private var catalog: Catalog
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var player: Player
    @State private var shareImage: Image?
    @State private var notify = DailyVerse.isOn

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 4) {
                    Text("امروز").font(Fonts.nastaliq(36)).foregroundStyle(Color.ink)
                    Text(Format.persianDate()).font(.subheadline).foregroundStyle(Color.inkSoft)
                }
                .padding(.top, 8)

                if let verse = catalog.verseOfDay() {
                    VerseCard(verse: verse)
                    actions(for: verse)
                }

                streak
                reminder
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 30)
        }
        .background { Color.parchment.ignoresSafeArea(); ManuscriptBackground().ignoresSafeArea() }
        .toolbar(.hidden, for: .navigationBar)
        .task { renderShareImage() }
    }

    @ViewBuilder
    private func actions(for verse: Verse) -> some View {
        HStack(spacing: 12) {
            if let shareImage {
                ShareLink(item: shareImage,
                          message: Text("\(verse.first)\n\(verse.second)\n— فردوسی"),
                          preview: SharePreview("بیت روز", image: shareImage)) {
                    Label("هم‌رسانی", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(GoldButtonStyle())
            }
            if let id = verse.story, let story = catalog.story(id) {
                NavigationLink(value: Route.story(id)) {
                    Label(story.title, systemImage: "book.fill")
                        .font(.headline)
                        .foregroundStyle(Color.lapis)
                        .padding(.vertical, 13)
                        .frame(maxWidth: .infinity)
                        .background(Color.card, in: Capsule())
                        .overlay(Capsule().strokeBorder(Color.gold))
                }
            }
        }
    }

    private var streak: some View {
        let days = progress.streak
        return HStack(spacing: 14) {
            ZStack {
                Shamse().fill(Color.vermilion.opacity(0.12))
                Image(systemName: "flame.fill").font(.title2).foregroundStyle(Color.vermilion)
            }
            .frame(width: 54, height: 54)
            VStack(alignment: .leading, spacing: 3) {
                Text(days > 0 ? "\(days.fa) روز پیاپی در سفر" : "سفر را امروز آغاز کن")
                    .font(.headline).foregroundStyle(Color.ink)
                Text("هر روز دست‌کم یک قسمت بشنو تا زنجیره نگسلد.")
                    .font(.footnote).foregroundStyle(Color.inkSoft)
            }
            Spacer(minLength: 0)
        }
        .card()
    }

    private var reminder: some View {
        Toggle(isOn: $notify) {
            VStack(alignment: .leading, spacing: 3) {
                Text("بیت روز هر بامداد").font(.headline).foregroundStyle(Color.ink)
                Text("ساعت \(DailyVerse.hour.fa) صبح یک بیت تازه برایت می‌فرستیم.")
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
                .background(Color.lapisDeep)
                .environment(\.layoutDirection, .rightToLeft))
        renderer.scale = 3
        if let ui = renderer.uiImage { shareImage = Image(uiImage: ui) }
    }
}

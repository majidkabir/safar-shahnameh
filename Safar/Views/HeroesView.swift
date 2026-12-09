import SwiftUI

/// The people of the Shahnameh.
struct HeroesView: View {
    @EnvironmentObject private var catalog: Catalog
    private let columns = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 4) {
                    Text("چهره‌ها").font(Fonts.nastaliq(36)).foregroundStyle(Color.ink).accessibilityAddTraits(.isHeader)
                    Text("شاهان، پهلوانان، دلدادگان و دیگر چهره‌های شاهنامه").font(.subheadline).foregroundStyle(Color.inkSoft)
                }
                .padding(.top, 8)
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(catalog.data.heroes) { hero in
                        NavigationLink(value: Route.hero(hero.id)) { HeroCard(hero: hero) }
                            .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 30)
        }
        .firmBottomEdge()
        .background { Color.parchment.ignoresSafeArea(); ManuscriptBackground().ignoresSafeArea() }
        .toolbar(.hidden, for: .navigationBar)
    }
}

private struct HeroCard: View {
    let hero: Hero
    @EnvironmentObject private var catalog: Catalog

    var body: some View {
        VStack(spacing: 8) {
            Medallion(letter: String(hero.name.prefix(1)), size: 64, tones: catalog.stories(with: hero.id).first?.tones)
            Text(hero.name).font(.headline).foregroundStyle(Color.ink)
            Text(hero.epithet).font(.caption).foregroundStyle(Color.inkSoft).lineLimit(1)
            let count = catalog.stories(with: hero.id).count
            if count > 0 {
                Text("\(count.fa) داستان")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Color.vermilion)
            }
        }
        .frame(maxWidth: .infinity)
        .card(padding: 14)
        .accessibilityElement(children: .combine)
    }
}

struct HeroView: View {
    let hero: Hero
    @EnvironmentObject private var catalog: Catalog

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 8) {
                    Medallion(letter: String(hero.name.prefix(1)), size: 96, tones: catalog.stories(with: hero.id).first?.tones)
                    Text(hero.name).font(Fonts.nastaliq(38)).foregroundStyle(Color.ink).accessibilityAddTraits(.isHeader)
                    Text(hero.epithet).font(.subheadline).foregroundStyle(Color.inkSoft)
                }
                .padding(.top, 12)

                Text(hero.about)
                    .lineSpacing(6)
                    .foregroundStyle(Color.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card()

                if !hero.relations.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionTitle("خویشان و پیوندها")
                        VStack(spacing: 0) {
                            ForEach(Array(hero.relations.enumerated()), id: \.offset) { i, relation in
                                if let other = catalog.hero(relation.id) {
                                    NavigationLink(value: Route.hero(other.id)) {
                                        HStack(spacing: 12) {
                                            Medallion(letter: String(other.name.prefix(1)), size: 40, tones: catalog.stories(with: other.id).first?.tones)
                                            Text(other.name).font(.body.weight(.medium)).foregroundStyle(Color.ink)
                                            Spacer()
                                            Text(relation.label)
                                                .font(.footnote.weight(.semibold))
                                                .foregroundStyle(Color.accentInk)
                                                .padding(.horizontal, 10).padding(.vertical, 4)
                                                .background(Color.accentInk.opacity(0.12), in: Capsule())
                                            Image(systemName: "chevron.left").font(.caption).foregroundStyle(Color.inkSoft)
                                        }
                                        .padding(10)
                                        .contentShape(Rectangle())
                                        .accessibilityElement(children: .ignore)
                                        .accessibilityLabel("\(other.name)، \(relation.label)")
                                    }
                                    .buttonStyle(.plain)
                                    if i < hero.relations.count - 1 { Divider().padding(.leading, 62) }
                                }
                            }
                        }
                        .card(padding: 4)
                    }
                }

                let stories = catalog.stories(with: hero.id)
                if !stories.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionTitle("در این داستان‌ها")
                        ForEach(stories) { story in
                            NavigationLink(value: Route.story(story.id)) {
                                HStack(spacing: 12) {
                                    Medallion(symbol: story.symbol, image: Paintings.thumb(for: story), size: 44, tones: story.tones)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(story.title).font(.body.weight(.semibold)).foregroundStyle(Color.ink)
                                        Text(catalog.era(story.era)?.title ?? "").font(.caption).foregroundStyle(Color.inkSoft)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.left").font(.caption).foregroundStyle(Color.inkSoft)
                                }
                                .card(padding: 10)
                                .accessibilityElement(children: .combine)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 30)
        }
        .firmBottomEdge()
        .background(Color.parchment.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
    }
}

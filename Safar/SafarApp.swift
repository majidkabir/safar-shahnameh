import SwiftUI

@main
struct SafarApp: App {
    @StateObject private var catalog = Catalog.shared
    @StateObject private var progress = ProgressStore.shared
    @StateObject private var player = Player.shared
    @StateObject private var router = Router.shared
    @StateObject private var downloads = Downloads.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(catalog)
                .environmentObject(progress)
                .environmentObject(player)
                .environmentObject(router)
                .environmentObject(downloads)
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "fa_IR"))
                .tint(.gold)
                .task {
                    await catalog.refresh()
                    await DailyVerse.schedule()
                }
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var catalog: Catalog
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var downloads: Downloads
    @State private var tab = 0
    @State private var paths: [[Route]] = [[], [], []]
    @State private var showPlayer = false
    @EnvironmentObject private var progress: ProgressStore
    @AppStorage("onboarded") private var onboarded = false

    var body: some View {
        TabView(selection: $tab) {
            page(0) { JourneyView() }
                .tabItem { Label("سفر", systemImage: "map.fill") }.tag(0)
            page(1) { TodayView() }
                .tabItem { Label("امروز", systemImage: "sun.horizon.fill") }.tag(1)
            page(2) { HeroesView() }
                .tabItem { Label("چهره‌ها", systemImage: "person.3.fill") }.tag(2)
        }
        .modifier(PlayerAccessory { showPlayer = true })
        .sheet(isPresented: $showPlayer) {
            NowPlayingView().presentationDragIndicator(.visible)
        }
        .alert("پخش نشد", isPresented: Binding(get: { player.failure != nil }, set: { if !$0 { player.failure = nil } })) {
            Button("باشه", role: .cancel) {}
        } message: {
            Text(player.failure ?? "")
        }
        .alert("دانلود کامل نشد", isPresented: Binding(get: { downloads.failure != nil }, set: { if !$0 { downloads.failure = nil } })) {
            Button("باشه", role: .cancel) {}
        } message: {
            Text(downloads.failure ?? "")
        }
        .fullScreenCover(isPresented: Binding(get: { !onboarded && !Demo.isOn || Demo.screen == "welcome" },
                                              set: { if !$0 { onboarded = true } })) {
            WelcomeView { onboarded = true }
        }
        .alert("بیت روز، هر بامداد؟", isPresented: $progress.offerVerseReminder) {
            Button("آری، ساعت ۸ صبح") { Task { _ = await DailyVerse.enable() } }
            Button("نه، سپاس", role: .cancel) {}
        } message: {
            Text("هر صبح یک بیت از شاهنامه.")
        }
        .onAppear(perform: openDemoScreen)
        .onReceive(router.$pending) { route in
            guard let route else { return }
            showPlayer = false
            tab = 0
            paths[0].append(route)
            router.pending = nil
        }
    }

    private func page<Content: View>(_ index: Int, @ViewBuilder _ content: () -> Content) -> some View {
        NavigationStack(path: $paths[index]) {
            content()
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .story(let id): if let s = catalog.story(id) { StoryView(story: s) }
                    case .hero(let id): if let h = catalog.hero(id) { HeroView(hero: h) }
                    }
                }
        }
        .modifier(LegacyMiniPlayerInset { showPlayer = true })
    }

    /// Screenshot mode: `-demo YES -screen journey|story|player|today|heroes|hero`.
    private func openDemoScreen() {
        guard Demo.isOn, let screen = Demo.screen else { return }
        let story = catalog.story(Demo.story)
        if let story, let episode = story.episodes.first(where: { $0.id == Demo.episode }) {
            player.play(episode, of: story)
        }
        switch screen {
        case "today": tab = 1
        case "heroes": tab = 2
        case "hero": tab = 2; paths[2] = [.hero("rostam")]
        case "story": paths[0] = [.story(Demo.story)]
        case "painting": paths[0] = [.story("bijan-manijeh")]
        case "player": showPlayer = true
        default: break
        }
    }
}

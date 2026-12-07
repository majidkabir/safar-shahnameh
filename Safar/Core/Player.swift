import AVFoundation
import MediaPlayer
import SwiftUI

/// One player for the whole app. Plays an episode as a queue of clips, keeps resume
/// positions, speed, sleep timer, background audio and lock-screen controls.
@MainActor
final class Player: ObservableObject {
    static let shared = Player()
    static let speeds: [Float] = [0.75, 1, 1.25, 1.5, 2]

    @Published private(set) var story: Story?
    @Published private(set) var episode: Episode?
    @Published private(set) var clipIndex = 0
    @Published private(set) var isPlaying = false
    @Published private(set) var position: Double = 0
    @Published private(set) var rate: Float = 1
    @Published private(set) var sleepAt: Date?
    @Published private(set) var sleepAtEnd = false
    @Published var failure: String?
    /// Set when a story has just been finished: the next story to offer.
    @Published private(set) var upNext: Story?
    /// The story just completed (for the seal moment).
    @Published private(set) var finishedStory: Story?

    private let av = AVPlayer()
    private var timeObserver: Any?
    private var observers: [NSObjectProtocol] = []
    private var sleepTask: Task<Void, Never>?
    private var clipStarts: [Double] = []
    private var loadedFile: String?

    var duration: Double { episode?.duration ?? 0 }
    var progress: Double { duration > 0 ? min(max(position / duration, 0), 1) : 0 }
    /// Stories she links to in the clip playing now.
    var refs: [String] {
        guard let clips = episode?.clips, clips.indices.contains(clipIndex) else { return [] }
        return clips[clipIndex].refs ?? []
    }
    /// Automatic transcript of the clip playing now.
    var clipText: String? {
        guard let clips = episode?.clips, clips.indices.contains(clipIndex) else { return nil }
        return clips[clipIndex].text
    }
    var question: String? {
        guard let clips = episode?.clips, clips.indices.contains(clipIndex) else { return nil }
        return clips[clipIndex].question
    }
    var nextEpisode: Episode? {
        guard let story, let episode, let i = story.episodes.firstIndex(of: episode),
              story.episodes.indices.contains(i + 1) else { return nil }
        return story.episodes[i + 1]
    }

    private init() {
        let saved = UserDefaults.standard.float(forKey: "player.rate")
        rate = Player.speeds.contains(saved) ? saved : 1
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        timeObserver = av.addPeriodicTimeObserver(forInterval: CMTime(seconds: 0.5, preferredTimescale: 600),
                                                  queue: .main) { [weak self] time in
            Task { @MainActor in self?.tick(time.seconds) }
        }
        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.clipEnded() }
        })
        observers.append(center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] note in
            let type = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            Task { @MainActor in
                if type == AVAudioSession.InterruptionType.began.rawValue { self?.pause() }
            }
        })
        observers.append(center.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main) { [weak self] note in
            let reason = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
            Task { @MainActor in
                if reason == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue { self?.pause() }
            }
        })
        observers.append(center.addObserver(forName: .AVPlayerItemFailedToPlayToEndTime, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.fail() }
        })
        setUpRemoteCommands()
    }

    // MARK: Playback

    func play(_ episode: Episode, of story: Story, from start: Double? = nil) {
        saveProgress(force: true)
        upNext = nil
        finishedStory = nil
        self.story = story
        self.episode = episode
        var sum: Double = 0
        clipStarts = episode.clips.map { clip in defer { sum += clip.duration }; return sum }
        var begin = start ?? ProgressStore.shared.position(of: episode)
        if begin > episode.duration - 5 { begin = 0 }
        if Demo.isOn {
            position = begin > 0 ? begin : episode.duration * 0.37
            clipIndex = clipFor(position).0
            isPlaying = true
            return
        }
        seek(to: begin, autoplay: true)
    }

    /// Plays the next unfinished episode of a story.
    func play(_ story: Story) {
        guard let episode = ProgressStore.shared.nextEpisode(in: story) else { return }
        play(episode, of: story)
    }

    func toggle() {
        guard episode != nil else { return }
        if Demo.isOn { isPlaying.toggle(); return }
        if isPlaying { pause() } else if av.currentItem == nil { seek(to: position, autoplay: true) } else { resume() }
    }

    func pause() {
        guard isPlaying else { return }
        av.pause()
        isPlaying = false
        saveProgress(force: true)
        updateNowPlaying()
    }

    private func resume() {
        try? AVAudioSession.sharedInstance().setActive(true)
        av.play()
        av.rate = rate
        isPlaying = true
        updateNowPlaying()
    }

    func skip(by seconds: Double) { seek(to: position + seconds, autoplay: isPlaying) }

    func seek(to target: Double, autoplay: Bool? = nil) {
        guard let episode else { return }
        let clamped = min(max(target, 0), max(episode.duration - 0.5, 0))
        position = clamped
        if Demo.isOn { clipIndex = clipFor(clamped).0; return }
        let play = autoplay ?? isPlaying
        // Gapless: one file for the whole episode when the server provides it.
        if let file = episode.file {
            if av.currentItem == nil || loadedFile != file {
                guard let url = Catalog.shared.url(forPath: file) else { fail(); return }
                loadedFile = file
                av.replaceCurrentItem(with: AVPlayerItem(url: url))
            }
            clipIndex = clipFor(clamped).0
            av.seek(to: CMTime(seconds: clamped, preferredTimescale: 600), toleranceBefore: .zero, toleranceAfter: .zero)
            if play { resume() } else { updateNowPlaying() }
            return
        }
        loadedFile = nil
        let (index, offset) = clipFor(clamped)
        if index != clipIndex || av.currentItem == nil {
            guard let url = Catalog.shared.url(for: episode.clips[index]) else { fail(); return }
            clipIndex = index
            av.replaceCurrentItem(with: AVPlayerItem(url: url))
        }
        av.seek(to: CMTime(seconds: offset, preferredTimescale: 600), toleranceBefore: .zero, toleranceAfter: .zero)
        if play { resume() } else { updateNowPlaying() }
    }

    func setRate(_ value: Float) {
        rate = value
        UserDefaults.standard.set(value, forKey: "player.rate")
        if isPlaying { av.rate = value }
        updateNowPlaying()
    }

    // MARK: Sleep timer

    func sleep(minutes: Int?) {
        sleepTask?.cancel()
        sleepAtEnd = false
        guard let minutes else { sleepAt = nil; return }
        let at = Date.now.addingTimeInterval(Double(minutes) * 60)
        sleepAt = at
        sleepTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(at.timeIntervalSinceNow))
            guard !Task.isCancelled else { return }
            self?.pause()
            self?.sleepAt = nil
        }
    }

    func sleepAtEndOfEpisode() {
        sleepTask?.cancel()
        sleepAt = nil
        sleepAtEnd = true
    }

    // MARK: Internals

    private func clipFor(_ time: Double) -> (Int, Double) {
        guard !clipStarts.isEmpty else { return (0, 0) }
        let index = clipStarts.lastIndex { $0 <= time } ?? 0
        return (index, time - clipStarts[index])
    }

    private func tick(_ seconds: Double) {
        guard !Demo.isOn, episode != nil, av.currentItem != nil, seconds.isFinite,
              clipStarts.indices.contains(clipIndex) else { return }
        if loadedFile != nil {
            position = seconds
            clipIndex = clipFor(seconds).0
        } else {
            position = clipStarts[clipIndex] + seconds
        }
        saveProgress()
    }

    private func clipEnded() {
        guard let episode, let story else { return }
        if loadedFile == nil, episode.clips.indices.contains(clipIndex + 1) {
            seek(to: clipStarts[clipIndex + 1], autoplay: true)
            return
        }
        ProgressStore.shared.markCompleted(episode)
        if sleepAtEnd {
            sleepAtEnd = false
            isPlaying = false
            av.replaceCurrentItem(with: nil)
            updateNowPlaying()
        } else if let next = nextEpisode {
            play(next, of: story, from: 0)
        } else {
            isPlaying = false
            av.replaceCurrentItem(with: nil)
            position = 0
            upNext = Catalog.shared.storyAfter(story.id)
            if ProgressStore.shared.isDone(story) { finishedStory = story }
            updateNowPlaying()
        }
    }

    private func fail() {
        isPlaying = false
        failure = "پخش این قسمت ممکن نشد. اتصال اینترنت را بررسی کنید."
        updateNowPlaying()
    }

    private func saveProgress(force: Bool = false) {
        guard let episode, position > 1 else { return }
        ProgressStore.shared.record(position: position, of: episode, force: force)
    }

    // MARK: Lock screen

    private func setUpRemoteCommands() {
        let c = MPRemoteCommandCenter.shared()
        c.playCommand.addTarget { [weak self] _ in Task { @MainActor in self?.toggle() }; return .success }
        c.pauseCommand.addTarget { [weak self] _ in Task { @MainActor in self?.pause() }; return .success }
        c.togglePlayPauseCommand.addTarget { [weak self] _ in Task { @MainActor in self?.toggle() }; return .success }
        c.skipForwardCommand.preferredIntervals = [15]
        c.skipBackwardCommand.preferredIntervals = [15]
        c.skipForwardCommand.addTarget { [weak self] _ in Task { @MainActor in self?.skip(by: 15) }; return .success }
        c.skipBackwardCommand.addTarget { [weak self] _ in Task { @MainActor in self?.skip(by: -15) }; return .success }
        c.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let e = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            Task { @MainActor in self?.seek(to: e.positionTime) }
            return .success
        }
    }

    private func updateNowPlaying() {
        guard let episode, let story else {
            MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
            return
        }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: episode.title,
            MPMediaItemPropertyAlbumTitle: story.title,
            MPMediaItemPropertyArtist: Narrator.name.isEmpty ? "سفر شاهنامه" : Narrator.name,
            MPMediaItemPropertyPlaybackDuration: episode.duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: position,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? Double(rate) : 0,
        ]
        // The story's painting on the lock screen and in Control Center.
        if let image = Paintings.image(for: story) {
            info[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }
}

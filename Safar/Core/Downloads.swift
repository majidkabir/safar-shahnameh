import Foundation

/// Keeps a story's audio on the device so it plays without internet (weak connections, flights).
/// Files live in Application Support/audio, mirroring their server paths, excluded from iCloud backup.
@MainActor
final class Downloads: ObservableObject {
    static let shared = Downloads()

    enum State: Equatable {
        case none
        case downloading(Double)
        case done
    }

    /// Story id → fraction done, while a download runs.
    @Published private(set) var running: [String: Double] = [:]
    /// Bumped when files are added or removed, so views re-check what is on disk.
    @Published private(set) var revision = 0
    @Published var failure: String?

    private var tasks: [String: Task<Void, Never>] = [:]
    @Published private var allTask: Task<Void, Never>?

    nonisolated private static var root: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("audio", isDirectory: true)
    }

    /// The local copy of a server path, if it has been downloaded.
    nonisolated static func localURL(forPath path: String) -> URL? {
        guard !path.hasPrefix("http") else { return nil }
        let url = root.appendingPathComponent(path)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    /// Every audio path a story needs: one file per episode when the server joins them, else its clips.
    static func paths(of story: Story) -> [String] {
        var seen = Set<String>()
        return story.episodes.flatMap { ep in ep.file.map { [$0] } ?? ep.clips.map(\.file) }
            .filter { seen.insert($0).inserted }
    }

    func state(of story: Story) -> State {
        _ = revision
        if let f = running[story.id] { return .downloading(f) }
        let paths = Downloads.paths(of: story)
        guard !paths.isEmpty else { return .none }
        return paths.allSatisfy { Downloads.localURL(forPath: $0) != nil } ? .done : .none
    }

    func download(_ story: Story) {
        guard tasks[story.id] == nil else { return }
        let paths = Downloads.paths(of: story)
        guard !paths.isEmpty else { return }
        running[story.id] = 0
        tasks[story.id] = Task { [weak self] in
            var done = 0
            for path in paths {
                if Task.isCancelled { break }
                if Downloads.localURL(forPath: path) == nil {
                    guard let remote = Catalog.shared.remoteURL(forPath: path) else { self?.stop(story, failed: true); return }
                    do {
                        let (tmp, response) = try await URLSession.shared.download(from: remote)
                        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
                        try Downloads.store(tmp, at: path)
                    } catch {
                        self?.stop(story, failed: !Task.isCancelled)
                        return
                    }
                }
                done += 1
                self?.running[story.id] = Double(done) / Double(paths.count)
            }
            self?.stop(story, failed: false)
        }
    }

    /// Every story that has audio, one after another (for listeners on weak connections).
    func downloadAll(_ stories: [Story]) {
        guard allTask == nil else { return }
        let todo = stories.filter { !$0.episodes.isEmpty && state(of: $0) == .none }
        guard !todo.isEmpty else { return }
        allTask = Task { [weak self] in
            for story in todo {
                guard let self, !Task.isCancelled else { break }
                self.download(story)
                await self.tasks[story.id]?.value
                if self.failure != nil { break }
            }
            self?.allTask = nil
        }
    }

    var isDownloadingAll: Bool { allTask != nil }

    func cancelAll() {
        allTask?.cancel()
        allTask = nil
        for (id, task) in tasks { task.cancel(); running[id] = nil }
        tasks = [:]
        revision += 1
    }

    func cancel(_ story: Story) {
        tasks[story.id]?.cancel()
        stop(story, failed: false)
    }

    func remove(_ story: Story) {
        cancel(story)
        for path in Downloads.paths(of: story) {
            try? FileManager.default.removeItem(at: Downloads.root.appendingPathComponent(path))
        }
        revision += 1
    }

    func removeAll() {
        allTask?.cancel()
        allTask = nil
        for task in tasks.values { task.cancel() }
        tasks = [:]
        running = [:]
        try? FileManager.default.removeItem(at: Downloads.root)
        revision += 1
    }

    /// Space used on the device by downloaded audio, in bytes.
    var bytesOnDisk: Int64 {
        _ = revision
        guard let files = FileManager.default.enumerator(at: Downloads.root, includingPropertiesForKeys: [.fileSizeKey]) else { return 0 }
        var total: Int64 = 0
        for case let url as URL in files {
            total += Int64((try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
        }
        return total
    }

    private func stop(_ story: Story, failed: Bool) {
        tasks[story.id] = nil
        running[story.id] = nil
        revision += 1
        if failed { failure = "دانلود «\(story.title)» کامل نشد. اتصال اینترنت را بررسی کنید و دوباره بزنید." }
    }

    private static func store(_ tmp: URL, at path: String) throws {
        let dest = root.appendingPathComponent(path)
        let fm = FileManager.default
        try fm.createDirectory(at: dest.deletingLastPathComponent(), withIntermediateDirectories: true)
        if fm.fileExists(atPath: dest.path) { try fm.removeItem(at: dest) }
        try fm.moveItem(at: tmp, to: dest)
        var top = root
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? top.setResourceValues(values)
    }
}

extension Int64 {
    /// "۴۵ مگابایت" style sizes.
    var faBytes: String {
        let f = ByteCountFormatter()
        f.allowedUnits = [.useMB, .useGB]
        f.countStyle = .file
        var text = f.string(fromByteCount: self)
        text = text.replacingOccurrences(of: "GB", with: "گیگابایت").replacingOccurrences(of: "MB", with: "مگابایت")
        let digits = Array("۰۱۲۳۴۵۶۷۸۹")
        return String(text.map { c in c.wholeNumberValue.map { digits[$0] } ?? (c == "." ? "٫" : c) })
    }
}

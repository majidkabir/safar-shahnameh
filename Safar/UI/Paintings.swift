import UIKit

/// Paintings bundled by tools/fetch_paintings.sh, looked up by story id.
enum Paintings {
    // Full-size pictures are large once decoded, so only the last few are kept; thumbnails all stay.
    private static let large: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 8
        return cache
    }()
    private static var small: [String: UIImage] = [:]
    private static var absent: Set<String> = []

    /// The painted scene alone, cut from the folio; the whole folio if the scene was not prepared.
    static func image(for story: Story) -> UIImage? {
        guard let painting = story.painting else { return nil }
        return load(painting.file + "-scene") ?? load(painting.file)
    }

    /// The whole folio, with its margins and text panels.
    static func folio(for story: Story) -> UIImage? {
        story.painting.flatMap { load($0.file) }
    }

    /// A small copy of the scene for medallions and the mini player.
    static func thumb(for story: Story) -> UIImage? {
        guard let painting = story.painting else { return nil }
        if let hit = small[painting.file] { return hit }
        guard let image = image(for: story) else { return nil }
        let scale = 360 / max(image.size.width, image.size.height, 1)
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let made = image.preparingThumbnail(of: size) ?? image
        small[painting.file] = made
        return made
    }

    private static func load(_ name: String) -> UIImage? {
        if let hit = large.object(forKey: name as NSString) { return hit }
        if absent.contains(name) { return nil }
        guard let url = Bundle.main.url(forResource: name, withExtension: "jpg"),
              let image = UIImage(contentsOfFile: url.path) else {
            absent.insert(name)
            return nil
        }
        large.setObject(image, forKey: name as NSString)
        return image
    }

    /// The credit line in Persian: the manuscript, the museum, and that it is public domain.
    static func creditFa(_ painting: Painting) -> String {
        guard painting.credit.contains("The Met") else { return painting.credit }
        if painting.credit.contains("Tahmasp") { return "نگاره از شاهنامهٔ شاه‌طهماسبی · موزهٔ متروپولیتن · مالکیت عمومی" }
        if painting.credit.contains("Great Mongol") { return "نگاره از شاهنامهٔ بزرگ ایلخانی · موزهٔ متروپولیتن · مالکیت عمومی" }
        return painting.credit
    }
}

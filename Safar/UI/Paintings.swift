import UIKit

/// Paintings bundled by tools/fetch_paintings.sh, looked up by story id.
enum Paintings {
    private static var cache: [String: UIImage] = [:]

    static func image(for story: Story) -> UIImage? {
        guard let painting = story.painting else { return nil }
        if let hit = cache[painting.file] { return hit }
        guard let url = Bundle.main.url(forResource: painting.file, withExtension: "jpg"),
              let image = UIImage(contentsOfFile: url.path) else { return nil }
        cache[painting.file] = image
        return image
    }

    /// The credit line in Persian. All current paintings are from the Shah Tahmasp Shahnameh at the Met.
    static func creditFa(_ painting: Painting) -> String {
        if painting.credit.contains("Tahmasp") && painting.credit.contains("Met") {
            return "نگاره از شاهنامهٔ شاه‌طهماسبی · موزهٔ متروپولیتن · مالکیت عمومی"
        }
        return painting.credit
    }
}

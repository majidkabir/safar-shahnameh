import SwiftUI
import UIKit

// Colours of Persian miniature painting: lapis, gold, vermilion, turquoise on parchment.
extension Color {
    static let lapis = Color(red: 0.11, green: 0.20, blue: 0.45)
    static let lapisDeep = Color(red: 0.05, green: 0.09, blue: 0.23)
    static let gold = Color(red: 0.81, green: 0.64, blue: 0.25)
    static let goldLight = Color(red: 0.95, green: 0.84, blue: 0.55)
    static let vermilion = Color(red: 0.71, green: 0.24, blue: 0.18)
    static let turquoise = Color(red: 0.17, green: 0.57, blue: 0.56)

    static let parchment = dynamic(light: (0.96, 0.93, 0.86), dark: (0.05, 0.07, 0.15))
    static let card = dynamic(light: (1.00, 0.985, 0.95), dark: (0.10, 0.13, 0.24))
    static let ink = dynamic(light: (0.18, 0.13, 0.09), dark: (0.94, 0.90, 0.81))
    static let inkSoft = dynamic(light: (0.42, 0.35, 0.28), dark: (0.70, 0.66, 0.58))
    static let line = dynamic(light: (0.85, 0.78, 0.62), dark: (0.24, 0.27, 0.40))
    /// Lapis on parchment, pale gold on the night-blue of dark mode (lapis there is unreadable).
    static let accentInk = dynamic(light: (0.11, 0.20, 0.45), dark: (0.95, 0.84, 0.55))

    private static func dynamic(light: (Double, Double, Double), dark: (Double, Double, Double)) -> Color {
        Color(uiColor: UIColor { trait in
            let c = trait.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: c.0, green: c.1, blue: c.2, alpha: 1)
        })
    }
}

enum Fonts {
    /// Noto Nastaliq (OFL, ships with iOS). An Iranian-style Nastaliq needs a licence first (docs/ART.md).
    /// Never below 20 pt: Nastaliq gets hard to read when small (docs/ART.md).
    static func nastaliq(_ size: CGFloat, relativeTo style: Font.TextStyle = .title) -> Font {
        // Scale with Dynamic Type, but never below 20 pt (small text sizes would otherwise shrink it).
        let scaled = UIFontMetrics(forTextStyle: style.uiStyle).scaledValue(for: size)
        return .custom("NotoNastaliqUrdu", fixedSize: max(scaled, 20))
    }

    /// Geeza Pro: the Naskh-style Arabic-script face that ships with iOS; follows Dynamic Type.
    static func naskhVerse(compact: Bool) -> Font {
        .custom("GeezaPro-Bold", size: compact ? 20 : 24, relativeTo: compact ? .title3 : .title2)
    }
}

/// Who is speaking: shown on the welcome screen, journey header, player and share cards.
extension Font.TextStyle {
    var uiStyle: UIFont.TextStyle {
        switch self {
        case .largeTitle: return .largeTitle
        case .title: return .title1
        case .title2: return .title2
        case .title3: return .title3
        case .headline: return .headline
        case .subheadline: return .subheadline
        case .callout: return .callout
        case .footnote: return .footnote
        case .caption: return .caption1
        case .caption2: return .caption2
        default: return .body
        }
    }
}

@MainActor
enum Narrator {
    static var name: String { Catalog.shared.data.narrator ?? "" }
    static var title: String { Catalog.shared.data.narratorTitle ?? "" }
}

extension Int {
    var fa: String {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "fa_IR")
        return f.string(from: NSNumber(value: self)) ?? String(self)
    }
}

enum Format {
    static func minutes(_ seconds: Double) -> String {
        let m = max(1, Int((seconds / 60).rounded()))
        if m < 60 { return "\(m.fa) دقیقه" }
        let h = m / 60, r = m % 60
        return r == 0 ? "\(h.fa) ساعت" : "\(h.fa) ساعت و \(r.fa) دقیقه"
    }

    static func clock(_ seconds: Double) -> String {
        let s = max(0, Int(seconds.isFinite ? seconds : 0))
        let mm = (s / 60).fa
        let ss = s % 60 < 10 ? "۰" + (s % 60).fa : (s % 60).fa
        return "\(mm):\(ss)"
    }

    static func persianDate(_ date: Date = .now) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .persian)
        f.locale = Locale(identifier: "fa_IR")
        f.dateFormat = "EEEE d MMMM"
        return f.string(from: date)
    }
}

struct CardStyle: ViewModifier {
    var padding: CGFloat = 16
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Color.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Color.line, lineWidth: 1))
    }
}

extension View {
    func card(padding: CGFloat = 16) -> some View { modifier(CardStyle(padding: padding)) }
}

struct GoldButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Color.lapisDeep)
            .padding(.horizontal, 20)
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity)
            .background(
                LinearGradient(colors: [.goldLight, .gold], startPoint: .top, endPoint: .bottom),
                in: Capsule())
            .overlay(Capsule().strokeBorder(Color.lapisDeep.opacity(0.15)))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

extension View {
    /// iOS 26+: a firmer blur where text scrolls under the glass tab bar, so nothing bleeds through at large sizes.
    @ViewBuilder func firmBottomEdge() -> some View {
        if #available(iOS 26.0, *) {
            self.scrollEdgeEffectStyle(.hard, for: .bottom)
        } else {
            self
        }
    }
}

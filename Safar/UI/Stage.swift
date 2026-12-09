import SwiftUI

/// Every story has its own colours, chosen from the pigments of Persian miniature painting (lapis,
/// malachite, vermilion, aubergine, turquoise, saffron). The home screen, the story page and the
/// player take their atmosphere from the story being told, so moving between stories changes the light.
struct Tones: Equatable {
    let deep: Color
    let mid: Color
    let glow: Color

    private init(_ deep: UInt32, _ mid: UInt32, _ glow: UInt32) {
        self.deep = Color(hex: deep)
        self.mid = Color(hex: mid)
        self.glow = Color(hex: glow)
    }

    static let lapis = Tones(0x0B1434, 0x1D3372, 0xF2D68C)
    static let aubergine = Tones(0x190F33, 0x43307A, 0xF0C987)
    static let oxblood = Tones(0x280D10, 0x70231F, 0xF3C77E)
    static let malachite = Tones(0x08211D, 0x17564A, 0xEFD58D)
    static let turquoise = Tones(0x06222D, 0x14596B, 0xF4DC9A)
    static let saffron = Tones(0x241606, 0x7A4A12, 0xF6D98F)
    static let plum = Tones(0x280E22, 0x6F2C58, 0xF2CF96)

    static func of(_ story: Story) -> Tones { byStory[story.id] ?? .lapis }
    static func of(id: String?) -> Tones { id.flatMap { byStory[$0] } ?? .lapis }

    private static let byStory: [String: Tones] = [
        "kiumars": .saffron, "hushang": .oxblood, "tahmuras": .malachite, "jamshid": .lapis,
        "zahhak": .aubergine, "fereydun": .lapis, "zal-simorgh": .turquoise, "zal-rudabeh": .plum,
        "haft-khan": .malachite, "rostam-sohrab": .plum, "siavash": .oxblood, "kaykhosrow": .lapis,
        "bijan-manijeh": .turquoise, "rostam-esfandiar": .malachite, "death-rostam": .aubergine,
        "eskandar": .turquoise, "ardashir": .saffron, "bahram-gur": .malachite,
        "anushirvan": .saffron, "khosrow-shirin": .plum, "yazdgerd": .aubergine,
    ]
}

extension Story {
    var tones: Tones { Tones.of(self) }
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

/// A slow-moving field of the story's colours: the air behind the player. Still when Reduce Motion is on.
struct Atmosphere: View {
    let tones: Tones
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            LinearGradient(colors: [tones.mid, tones.deep], startPoint: .top, endPoint: .bottom)
            if #available(iOS 18.0, *) {
                TimelineView(.animation(minimumInterval: 1.0 / 20, paused: reduceMotion || Demo.isOn)) { context in
                    mesh(Float(context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3600)))
                }
            }
            ManuscriptBackground(tint: tones.glow, opacity: 0.08)
        }
        .ignoresSafeArea()
    }

    @available(iOS 18.0, *)
    private func mesh(_ t: Float) -> some View {
        let a: Float = 0.5 + 0.10 * sin(t * 0.23)
        let b: Float = 0.5 + 0.20 * sin(t * 0.17)
        let c: Float = 0.5 + 0.16 * cos(t * 0.13)
        let d: Float = 0.5 + 0.10 * cos(t * 0.19)
        let points: [SIMD2<Float>] = [
            SIMD2<Float>(0, 0), SIMD2<Float>(0.5, 0), SIMD2<Float>(1, 0),
            SIMD2<Float>(0, a), SIMD2<Float>(b, c), SIMD2<Float>(1, d),
            SIMD2<Float>(0, 1), SIMD2<Float>(0.5, 1), SIMD2<Float>(1, 1),
        ]
        let ember = tones.mid.mix(with: tones.glow, by: 0.22)
        let colors: [Color] = [tones.mid, tones.deep, tones.mid,
                               tones.deep, ember, tones.deep,
                               tones.deep, tones.mid, tones.deep]
        return MeshGradient(width: 3, height: 3, points: points, colors: colors)
    }
}

/// The pointed arch of Persian architecture and manuscript borders: the app's frame for paintings.
struct PersianArch: Shape {
    /// How much of the height the curve of the arch takes.
    var rise: CGFloat = 0.30
    var corner: CGFloat = 18

    func path(in r: CGRect) -> Path {
        var p = Path()
        let spring = min(r.height * rise, r.width * 0.66)
        let c = min(corner, r.width / 4)
        p.move(to: CGPoint(x: r.minX + c, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.minX, y: r.maxY - c), control: CGPoint(x: r.minX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + spring))
        // Four-centred arch: tight at the shoulder, then a flatter sweep up to the point.
        p.addCurve(to: CGPoint(x: r.midX, y: r.minY),
                   control1: CGPoint(x: r.minX, y: r.minY + spring * 0.38),
                   control2: CGPoint(x: r.minX + r.width * 0.24, y: r.minY + spring * 0.14))
        p.addCurve(to: CGPoint(x: r.maxX, y: r.minY + spring),
                   control1: CGPoint(x: r.maxX - r.width * 0.24, y: r.minY + spring * 0.14),
                   control2: CGPoint(x: r.maxX, y: r.minY + spring * 0.38))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - c))
        p.addQuadCurve(to: CGPoint(x: r.maxX - c, y: r.maxY), control: CGPoint(x: r.maxX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

/// A painting that is never quite still: a very slow drift and zoom, the way a storyteller's eye
/// moves over a picture. Off when Reduce Motion is on, and in screenshots.
struct KenBurns: ViewModifier {
    @State private var moved = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .scaleEffect(moved ? 1.16 : 1.03)
            .offset(x: moved ? -10 : 8, y: moved ? -14 : 6)
            .animation(.easeInOut(duration: 26).repeatForever(autoreverses: true), value: moved)
            .onAppear { if !reduceMotion && !Demo.isOn { moved = true } }
    }
}

extension View {
    /// Liquid Glass on iOS 26, frosted material before it: for small controls that sit on a painting.
    @ViewBuilder func glassChip() -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular.interactive())
        } else {
            self.background(.ultraThinMaterial, in: Capsule())
        }
    }
}

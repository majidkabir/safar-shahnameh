import SwiftUI

/// Eight-pointed star (شمسه / ستارهٔ هشت‌پر), the basic motif of Persian ornament.
struct Shamse: Shape {
    var points = 8
    var inner: CGFloat = 0.72

    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        var p = Path()
        for i in 0..<(points * 2) {
            let angle = Double(i) * .pi / Double(points) - .pi / 2
            let radius = i.isMultiple(of: 2) ? r : r * inner
            let pt = CGPoint(x: c.x + cos(angle) * radius, y: c.y + sin(angle) * radius)
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }
}

/// Faint repeating stars, like the gilded margins of a manuscript page.
struct ManuscriptBackground: View {
    var tint: Color = .gold
    var opacity: Double = 0.10

    var body: some View {
        Canvas { ctx, size in
            let step: CGFloat = 54
            var row = 0
            var y: CGFloat = 0
            while y < size.height + step {
                var x: CGFloat = row.isMultiple(of: 2) ? 0 : step / 2
                while x < size.width + step {
                    let rect = CGRect(x: x - 9, y: y - 9, width: 18, height: 18)
                    ctx.stroke(Shamse().path(in: rect), with: .color(tint.opacity(opacity)), lineWidth: 1)
                    x += step
                }
                y += step * 0.866
                row += 1
            }
        }
        .allowsHitTesting(false)
    }
}

/// Double gold rule with stars in the corners.
struct GoldFrame: View {
    var radius: CGFloat = 22
    var inset: CGFloat = 7

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(Color.gold, lineWidth: 1.5)
            RoundedRectangle(cornerRadius: radius - inset / 2, style: .continuous)
                .strokeBorder(Color.gold.opacity(0.55), lineWidth: 0.8)
                .padding(inset)
            GeometryReader { geo in
                let w = geo.size.width, h = geo.size.height, d: CGFloat = inset + 10
                ForEach(0..<4, id: \.self) { i in
                    Shamse()
                        .fill(Color.gold)
                        .frame(width: 10, height: 10)
                        .position(x: i % 2 == 0 ? d : w - d, y: i < 2 ? d : h - d)
                }
            }
        }
        .allowsHitTesting(false)
    }
}

/// A small divider: line · star · line.
struct OrnamentDivider: View {
    var body: some View {
        HStack(spacing: 10) {
            Rectangle().fill(LinearGradient(colors: [.clear, .gold], startPoint: .leading, endPoint: .trailing)).frame(height: 1)
            Shamse().fill(Color.gold).frame(width: 12, height: 12)
            Rectangle().fill(LinearGradient(colors: [.gold, .clear], startPoint: .leading, endPoint: .trailing)).frame(height: 1)
        }
        .accessibilityHidden(true)
    }
}

/// Round emblem for a story or character: lapis disc, gold star, symbol or letter.
struct Medallion: View {
    var symbol: String? = nil
    var letter: String? = nil
    var image: UIImage? = nil
    var size: CGFloat = 76
    var done = false
    /// The story's colours, for emblems that belong to one story; lapis otherwise.
    var tones: Tones? = nil

    var body: some View {
        ZStack {
            Circle().fill(
                RadialGradient(colors: done ? [.goldLight, .gold] : [tones?.mid ?? .lapis, tones?.deep ?? .lapisDeep],
                               center: .center, startRadius: 2, endRadius: size * 0.6))
            Shamse()
                .stroke(done ? Color.lapisDeep.opacity(0.35) : Color.gold.opacity(0.55), lineWidth: 1.2)
                .padding(size * 0.12)
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size - 6, height: size - 6)
                    .clipShape(Circle())
                    .opacity(done ? 1 : 0.92)
            } else if let symbol {
                Image(systemName: symbol)
                    .font(.system(size: size * 0.30, weight: .semibold))
                    .foregroundStyle(done ? Color.lapisDeep : Color.goldLight)
            } else if let letter {
                Text(letter)
                    .font(size * 0.36 >= 20 ? Fonts.nastaliq(size * 0.36) : .system(size: size * 0.4, weight: .bold))
                    .foregroundStyle(done ? Color.lapisDeep : Color.goldLight)
                    .offset(y: -size * 0.04)
            }
            Circle().strokeBorder(Color.gold, lineWidth: 2)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

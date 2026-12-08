import AVFoundation
import SwiftUI

/// The first 60 seconds (docs/CONCEPT.md §4.1): her welcome, the first verse line by line, then the journey.
/// Plays Resources/welcome.m4a (her 20 s welcome) if it is in the bundle.
struct WelcomeView: View {
    var done: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step = 0
    @State private var audio: AVAudioPlayer?

    var body: some View {
        ZStack {
            LinearGradient(colors: [.lapis, .lapisDeep], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            ManuscriptBackground(tint: .goldLight, opacity: 0.10).ignoresSafeArea()
            VStack(spacing: 26) {
                Spacer()
                Shamse(points: 16, inner: 0.86)
                    .fill(Color.gold.opacity(0.85))
                    .frame(width: 70, height: 70)
                    .opacity(step >= 1 ? 1 : 0)
                    .accessibilityHidden(true)
                VStack(spacing: 26) {
                    Text("به نام خداوند جان و خرد")
                        .font(Fonts.nastaliq(32))
                        .opacity(step >= 2 ? 1 : 0)
                    OrnamentDivider().frame(width: 150).opacity(step >= 3 ? 1 : 0)
                    Text("کزین برتر اندیشه برنگذرد")
                        .font(Fonts.nastaliq(32))
                        .opacity(step >= 3 ? 1 : 0)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("به نام خداوند جان و خرد، کزین برتر اندیشه برنگذرد. فردوسی")
                VStack(spacing: 6) {
                    Text("شاهنامه، داستان به داستان")
                        .font(.body)
                        .foregroundStyle(.white.opacity(0.85))
                    if !Narrator.name.isEmpty {
                        Text("با صدای \(Narrator.name)").font(.headline).foregroundStyle(Color.goldLight)
                        Text(Narrator.title).font(.footnote).foregroundStyle(.white.opacity(0.7))
                    }
                }
                .opacity(step >= 4 ? 1 : 0)
                .padding(.top, 10)
                .accessibilityElement(children: .combine)
                Spacer()
                Button {
                    audio?.stop()
                    done()
                } label: {
                    Label("آغاز سفر", systemImage: "map.fill")
                }
                .buttonStyle(GoldButtonStyle())
                .frame(maxWidth: 280)
                .opacity(step >= 4 ? 1 : 0)
                .padding(.bottom, 30)
            }
            .foregroundStyle(Color.goldLight)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 24)
        }
        .task { await play() }
    }

    private func play() async {
        if let url = Bundle.main.url(forResource: "welcome", withExtension: "m4a") {
            audio = try? AVAudioPlayer(contentsOf: url)
            audio?.play()
        }
        if Demo.isOn || reduceMotion { step = 4; return }
        for next in 1...4 {
            try? await Task.sleep(for: .seconds(next == 1 ? 0.4 : 1.6))
            withAnimation(.easeOut(duration: 0.4)) { step = next }
        }
    }
}

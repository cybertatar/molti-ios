import SwiftUI
import UIKit

@MainActor
private final class HangingMoltiAssets {
    static let shared = HangingMoltiAssets()
    private var cache: [String: UIImage] = [:]

    func image(named id: String) -> UIImage? {
        if let cached = cache[id] { return cached }
        let url = Bundle.main.url(forResource: id, withExtension: "png", subdirectory: "molti")
            ?? Bundle.main.url(forResource: id, withExtension: "png")
        guard let url, let img = UIImage(contentsOfFile: url.path) else { return nil }
        cache[id] = img
        return img
    }
}

/// Custom Bezier stretchy slime tether hanging seamlessly from the bottom edge
/// of the iPhone Dynamic Island right into Molti's stretched droplet crown.
private struct SlimeTetherView: View {
    let length: CGFloat
    let tension: CGFloat
    let collarScale: CGFloat

    var body: some View {
        let clampedLen = max(0, length)
        let canvasW: CGFloat = 64
        let topHalfW: CGFloat = (24 - tension * 5) * collarScale
        let waistHalfW: CGFloat = max(3.5, (13.5 - tension * 8.2) * collarScale)
        let bottomHalfW: CGFloat = (6.8 - tension * 1.1) * collarScale
        let cx = canvasW / 2

        let bodyPath = Path { p in
            p.move(to: CGPoint(x: cx - topHalfW, y: 0))
            p.addCurve(
                to: CGPoint(x: cx - waistHalfW, y: clampedLen * 0.56),
                control1: CGPoint(x: cx - topHalfW * 0.85, y: clampedLen * 0.22),
                control2: CGPoint(x: cx - waistHalfW * 1.15, y: clampedLen * 0.36)
            )
            p.addCurve(
                to: CGPoint(x: cx - bottomHalfW, y: clampedLen + 14),
                control1: CGPoint(x: cx - waistHalfW * 0.92, y: clampedLen * 0.78),
                control2: CGPoint(x: cx - bottomHalfW * 1.05, y: clampedLen * 0.94)
            )
            p.addLine(to: CGPoint(x: cx + bottomHalfW, y: clampedLen + 14))
            p.addCurve(
                to: CGPoint(x: cx + waistHalfW, y: clampedLen * 0.56),
                control1: CGPoint(x: cx + bottomHalfW * 1.05, y: clampedLen * 0.94),
                control2: CGPoint(x: cx + waistHalfW * 0.92, y: clampedLen * 0.78)
            )
            p.addCurve(
                to: CGPoint(x: cx + topHalfW, y: 0),
                control1: CGPoint(x: cx + waistHalfW * 1.15, y: clampedLen * 0.36),
                control2: CGPoint(x: cx + topHalfW * 0.85, y: clampedLen * 0.22)
            )
            p.closeSubpath()
        }

        let leftEdge = Path { p in
            p.move(to: CGPoint(x: cx - topHalfW, y: 0))
            p.addCurve(
                to: CGPoint(x: cx - waistHalfW, y: clampedLen * 0.56),
                control1: CGPoint(x: cx - topHalfW * 0.85, y: clampedLen * 0.22),
                control2: CGPoint(x: cx - waistHalfW * 1.15, y: clampedLen * 0.36)
            )
            p.addCurve(
                to: CGPoint(x: cx - bottomHalfW, y: clampedLen + 12),
                control1: CGPoint(x: cx - waistHalfW * 0.92, y: clampedLen * 0.78),
                control2: CGPoint(x: cx - bottomHalfW * 1.05, y: clampedLen * 0.94)
            )
        }

        let rightEdge = Path { p in
            p.move(to: CGPoint(x: cx + topHalfW, y: 0))
            p.addCurve(
                to: CGPoint(x: cx + waistHalfW, y: clampedLen * 0.56),
                control1: CGPoint(x: cx + topHalfW * 0.85, y: clampedLen * 0.22),
                control2: CGPoint(x: cx + waistHalfW * 1.15, y: clampedLen * 0.36)
            )
            p.addCurve(
                to: CGPoint(x: cx + bottomHalfW, y: clampedLen + 12),
                control1: CGPoint(x: cx + waistHalfW * 0.92, y: clampedLen * 0.78),
                control2: CGPoint(x: cx + bottomHalfW * 1.05, y: clampedLen * 0.94)
            )
        }

        let shinePath = Path { p in
            let sX = cx - waistHalfW * 0.48
            p.move(to: CGPoint(x: cx - topHalfW * 0.48, y: 4))
            p.addQuadCurve(
                to: CGPoint(x: sX, y: clampedLen * 0.78),
                control: CGPoint(x: sX - 1.5, y: clampedLen * 0.42)
            )
        }

        return ZStack {
            bodyPath.fill(
                LinearGradient(
                    colors: [
                        Color(red: 0.69, green: 0.89, blue: 1.0),
                        Color(red: 0.49, green: 0.79, blue: 0.98),
                        Color(red: 0.62, green: 0.86, blue: 1.0),
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            shinePath.stroke(
                Color.white.opacity(0.72),
                style: StrokeStyle(lineWidth: 2.2, lineCap: .round)
            )
            leftEdge.stroke(
                Color(red: 0.17, green: 0.27, blue: 0.38),
                style: StrokeStyle(lineWidth: 2.2, lineCap: .round)
            )
            rightEdge.stroke(
                Color(red: 0.17, green: 0.27, blue: 0.38),
                style: StrokeStyle(lineWidth: 2.2, lineCap: .round)
            )
        }
        .frame(width: canvasW, height: clampedLen + 14)
    }
}

@MainActor
private func deviceTopSafeAreaInset() -> CGFloat {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let window = scenes.flatMap(\.windows).first(where: \.isKeyWindow) ?? scenes.first?.windows.first
    return window?.safeAreaInsets.top ?? 0
}

/// Tracks vertical overscroll on any ScrollView and smoothly oozes Molti out from
/// beneath the iPhone Dynamic Island like elastic translucent slime.
struct DynamicIslandKeglOverlay: View {
    let overscroll: CGFloat

    @State private var didFireHaptic = false
    @State private var phraseIndex = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale

    private let hangDelay: CGFloat = 10
    private let maxPull: CGFloat = 120
    private let moltiSize: CGFloat = 82
    private var phrases: [String] {
        locale.language.languageCode?.identifier == "en"
            ? [
                "stretchy!",
                "holding on!",
                "won't unstick!",
                "bloop!",
                "i'm pure jelly!",
                "hey, that tickles!",
                "ceiling ahead!",
                "about to pop!",
                "slipping down!",
                "launch me to space!",
                "melted cheese mode!",
                "i'm gum now...",
            ]
            : [
                "ой, тянусь!",
                "держись!",
                "не отклеюсь!",
                "бульк!",
                "я же желешка!",
                "ай, щекотно!",
                "выше уже потолок!",
                "сейчас чпокну!",
                "скольжу вниз!",
                "отпусти, я в космос!",
                "тянусь как сыр!",
                "ну всё, я жвачка...",
            ]
    }

    var body: some View {
        let raw = max(0, overscroll - hangDelay)
        let extra = max(0, raw - maxPull)
        let p = min(1, raw / maxPull)
        let emerge = min(1, p / 0.42)
        let e = emerge * emerge * (3 - 2 * emerge)
        let stretch = max(0, (p - 0.42) / 0.58)
        let tension = min(1, stretch + extra / 140)
        let tetherLen = 12 * e + stretch * 44 + min(26, extra * 0.35)
        let collarScale = 0.4 + 0.6 * e
        let oozeOpacity = min(1, raw / 14)

        GeometryReader { geo in
            let globalMinY = geo.frame(in: .global).minY
            let topInset = deviceTopSafeAreaInset()
            let screenTopAnchor: CGFloat = topInset >= 54 ? 44 : (topInset >= 44 ? 30 : 0)
            let localAnchorY = screenTopAnchor - globalMinY

            if raw > 0.5 {
                TimelineView(.animation(paused: reduceMotion || p < 0.25)) { timeline in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    let frameId: String = {
                        if p < 0.55 { return "hang_01" }
                        if p < 0.85 { return "hang_02" }
                        if reduceMotion { return "hang_03" }
                        return Int(t * 4.5) % 2 == 0 ? "hang_03" : "hang_02"
                    }()
                    let swayAngle: Double = reduceMotion ? 0 : sin(t * 6.0) * 4.5 * Double(e * p)
                    let elasticY: CGFloat = reduceMotion ? 0 : sin(t * 9.0) * 1.4 * p
                    let moltiY = (-moltiSize + 4) * (1 - e) + (tetherLen - 15) * e + elasticY
                    let scaleX = (0.52 + 0.48 * e) * (1 - tension * 0.06)
                    let scaleY = (0.68 + 0.32 * e) * (1 + tension * 0.08)
                    let img = HangingMoltiAssets.shared.image(named: frameId)

                    ZStack(alignment: .top) {
                        ZStack(alignment: .top) {
                            // Stretchy Bezier slime tether anchored at Dynamic Island bottom edge
                            SlimeTetherView(length: tetherLen, tension: tension, collarScale: collarScale)

                            // Dangling Molti sprite smoothly oozing out from behind the clip edge
                            Group {
                                if let img {
                                    Image(uiImage: img)
                                        .resizable()
                                        .scaledToFit()
                                } else {
                                    Circle().fill(BrandPalette.accent.opacity(0.4))
                                }
                            }
                            .frame(width: moltiSize, height: moltiSize)
                            .offset(y: moltiY)
                            .scaleEffect(x: scaleX, y: scaleY, anchor: .top)

                            // Cute speech pill near peak stretch
                            if p > 0.82 {
                                Text(phrases[phraseIndex % phrases.count])
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(.primary)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .background(.ultraThinMaterial, in: Capsule())
                                    .overlay(Capsule().strokeBorder(BrandPalette.accent.opacity(0.28), lineWidth: 0.8))
                                    .offset(x: 68, y: tetherLen + 20)
                                    .transition(.scale(scale: 0.7).combined(with: .opacity))
                            }
                        }
                        .frame(width: moltiSize, height: 240, alignment: .top)
                        .rotationEffect(.degrees(swayAngle), anchor: .top)
                        .opacity(oozeOpacity)
                    }
                    .frame(width: geo.size.width, height: 240, alignment: .top)
                    .clipped()
                    .offset(y: localAnchorY)
                }
                .allowsHitTesting(false)
            }
        }
        .ignoresSafeArea(edges: .top)
        .allowsHitTesting(false)
        .onChange(of: p >= 0.94) { _, isFull in
            if isFull && !didFireHaptic {
                didFireHaptic = true
                phraseIndex = (phraseIndex + 1) % phrases.count
                Haptics.tap()
            } else if !isFull {
                didFireHaptic = false
            }
        }
    }
}

/// Modifier that observes a ScrollView's top overscroll and stretches Molti from the Dynamic Island.
struct DynamicIslandKeglModifier: ViewModifier {
    @State private var overscroll: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: CGFloat.self) { geo in
                max(0, -(geo.contentOffset.y + geo.contentInsets.top))
            } action: { _, newValue in
                overscroll = newValue
            }
            .overlay(alignment: .top) {
                DynamicIslandKeglOverlay(overscroll: overscroll)
            }
    }
}

extension View {
    func dynamicIslandKeglOverscroll() -> some View {
        modifier(DynamicIslandKeglModifier())
    }
}

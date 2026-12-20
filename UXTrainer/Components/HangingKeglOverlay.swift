import SwiftUI

/// Animated 24x32 pixel-art sprite of Kegle desperately trying to scramble back onto the Dynamic Island.
/// Frame 0: left hind leg kicked up, tail right.
/// Frame 1: right hind leg kicked up, tail left, open mouth ("мяу!").
/// Frame 2: both hind legs tucked up trying to pull back up, tail curled left.
struct HangingKeglSprite: View {
    var width: CGFloat = 68
    var frame: Int = 0

    private static let headTop: [String] = [
        "KKKK................KKKK",
        "KWWK................KWWK",
        "KWWK..K..........K..KWWK",
        "KWWK.KOK........KOK.KWWK",
        "KWWK.KOOK......KOOK.KWWK",
        "KWWKKOOOKKKKKKKKOOOKKWWK",
        ".KWWKWWWWWWWWWWWWWWKWWK.",
        ".KWWKWWEEWWWWWWEEWWKWWK.",
        "SSKWWWWEEWWWWWWEEWWWWKSS",
        "SSKWWWWWWWWOOWWWWWWWWKSS",
    ]

    private static let mouthNormal: [String] = [
        "..KWWWWWWWWMMWWWWWWWWK..",
        "...KWWWWWWMWWMWWWWWWK...",
        "....KKWWWWWMMWWWWWKK....",
    ]

    private static let mouthMeow: [String] = [
        "..KWWWWWWWWMMWWWWWWWWK..",
        "...KWWWWWWMRRMWWWWWWK...",
        "....KKWWWWWMMWWWWWKK....",
    ]

    private static let torso: [String] = [
        "......KRGRGRGRGRGK......",
        ".....KWWWWWWWWWWWWK.....",
        ".....KWWWWWWWWWWWWK.....",
        ".....KWWWWWWWWWWWWK.....",
        ".....KWWWWWWWWWWWWK.....",
        ".....KWWWWWWWWWWWWK.....",
        ".....KWWWWWWWWWWWWK.....",
        ".....KWWWWWWWWWWWWK.....",
        ".....KWWWWWWWWWWWWK.....",
        ".....KWWWWWWWWWWWWK.....",
    ]

    // Frame 0: left leg tucked/kicking, right leg extended, tail right
    private static let legsFrame0: [String] = [
        "....KKWWWWKKKKWWWWK.....",
        "...KWWWK......KWWWKT....",
        "...KKKK.......KWWWK.T...",
        "..............KWWWK..T..",
        "..............KWWWK..T..",
        "..............KWWWK...T.",
        "..............KKKKK...T.",
        "......................T.",
        ".....................T..",
    ]

    // Frame 1: right leg tucked/kicking, left leg extended, tail left
    private static let legsFrame1: [String] = [
        ".....KWWWWKKKKWWWWKK....",
        "...TKWWWK......KWWWK....",
        "..T.KWWWK.......KKKK....",
        ".T..KWWWK...............",
        ".T..KWWWK...............",
        "T...KWWWK...............",
        "T...KKKKK...............",
        ".T......................",
        "..T.....................",
    ]

    // Frame 2: both hind legs tucked up scrambling to climb back onto Dynamic Island!
    private static let legsFrame2: [String] = [
        "....KKWWWWKKKKWWWWKK....",
        "...KWWWK........KWWWKT..",
        "...KWWWK........KWWWK.T.",
        "...KKKK..........KKKK..T",
        ".......................T",
        "......................T.",
        ".....................T..",
        "........................",
        "........................",
    ]

    private static let allFrames: [[String]] = [
        headTop + mouthNormal + torso + legsFrame0,
        headTop + mouthMeow + torso + legsFrame1,
        headTop + mouthNormal + torso + legsFrame2,
    ]

    private var height: CGFloat {
        width * (32.0 / 24.0)
    }

    var body: some View {
        let rows = Self.allFrames[abs(frame) % Self.allFrames.count]
        Canvas { context, size in
            let cellW = size.width / 24.0
            let cellH = size.height / 32.0

            for (y, row) in rows.enumerated() {
                for (x, ch) in row.enumerated() {
                    guard let color = Self.color(for: ch) else { continue }
                    let rect = CGRect(
                        x: CGFloat(x) * cellW,
                        y: CGFloat(y) * cellH,
                        width: cellW + 0.35,
                        height: cellH + 0.35
                    )
                    context.fill(Path(rect), with: .color(color))
                }
            }
        }
        .frame(width: width, height: height)
        .accessibilityHidden(true)
    }

    private static func color(for ch: Character) -> Color? {
        switch ch {
        case "K", "E", "M", "T":
            return Color(red: 0.12, green: 0.13, blue: 0.16)
        case "W":
            return .white
        case "O":
            return Color(red: 0.96, green: 0.56, blue: 0.16)
        case "S":
            return Color(red: 0.58, green: 0.64, blue: 0.72)
        case "R":
            return Color(red: 0.94, green: 0.34, blue: 0.32)
        case "G":
            return Color(red: 0.98, green: 0.78, blue: 0.22)
        default:
            return nil
        }
    }
}

/// Tracks vertical overscroll on any ScrollView and hangs an animated scrambling Kegle
/// right beneath the iPhone Dynamic Island when the user pulls past the threshold.
struct DynamicIslandKeglOverlay: View {
    let overscroll: CGFloat

    @State private var didFireHaptic = false
    @State private var phraseIndex = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale

    private let hangDelay: CGFloat = 44
    private let catWidth: CGFloat = 68
    private var catHeight: CGFloat { catWidth * (32.0 / 24.0) }
    private var phrases: [String] {
        locale.language.languageCode?.identifier == "en"
            ? ["hanging on!", "whoa!", "meow!", "let go!"]
            : ["держусь!", "ой!", "мяу!", "пускай!"]
    }

    var body: some View {
        let raw = max(0, overscroll - hangDelay)
        let shown = min(raw, catHeight)
        let progress = shown / catHeight

        GeometryReader { geo in
            let globalMinY = geo.frame(in: .global).minY
            let screenTopAnchor: CGFloat = 46
            let localAnchorY = screenTopAnchor - globalMinY

            if shown > 0.5 {
                TimelineView(.animation(paused: reduceMotion || progress < 0.25)) { timeline in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    // Scramble cycle (~6.5 fps kicking legs & wagging tail)
                    let frameIndex = reduceMotion ? 0 : Int(t * 6.5) % 3
                    // Rhythmic "pull up -> slip back" struggle along Y
                    let strugglePull: CGFloat = reduceMotion ? 0 : (-abs(sin(t * 5.2)) * 5.0 * progress)
                    // Lively side-to-side dangle wiggle anchored at the paws gripping the Dynamic Island
                    let wiggleAngle: Double = reduceMotion ? 0 : (sin(t * 7.8) * 5.5 * Double(progress))

                    ZStack(alignment: .topLeading) {
                        HangingKeglSprite(width: catWidth, frame: frameIndex)
                            .rotationEffect(.degrees(wiggleAngle), anchor: .top)
                            .offset(y: -(catHeight - shown) + strugglePull)
                            .frame(width: catWidth, height: catHeight, alignment: .top)
                            .clipped()

                        // Tiny cute comic speech bubble when fully hanging
                        if progress > 0.82 {
                            Text(phrases[phraseIndex % phrases.count])
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.primary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(.ultraThinMaterial, in: Capsule())
                                .overlay(Capsule().strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.75))
                                .offset(x: catWidth + 4, y: 16 + strugglePull * 0.5)
                                .transition(.scale(scale: 0.7).combined(with: .opacity))
                        }
                    }
                    .frame(width: catWidth, height: catHeight, alignment: .top)
                    .position(x: geo.size.width / 2, y: localAnchorY + catHeight / 2)
                }
                .allowsHitTesting(false)
            }
        }
        .ignoresSafeArea(edges: .top)
        .allowsHitTesting(false)
        .onChange(of: progress >= 0.96) { _, isFull in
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

/// Modifier that observes a ScrollView's top overscroll and renders Hanging Kegle at the Dynamic Island.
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

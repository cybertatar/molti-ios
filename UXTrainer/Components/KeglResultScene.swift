import SwiftUI

/// Animated pixel-art mascot scene for the Quiz Summary screen.
/// - `isSuccess == true`: Happy Kegle joyfully jumping and batting a bouncing yarn ball with twinkling sparkles.
/// - `isSuccess == false`: Grumpy/sad Kegle sitting next to an empty food bowl, flicking his tail in annoyance.
struct KeglResultScene: View {
    let isSuccess: Bool
    let isPerfect: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale

    private var isEn: Bool {
        locale.language.languageCode?.identifier == "en"
    }

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { timeline in
            let t = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate
            if isSuccess {
                happyScene(t: t)
            } else {
                sadScene(t: t)
            }
        }
        .frame(height: 172)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            isSuccess
                ? (isEn ? "Happy cat Kegle jumping and playing with a yarn ball" : "Довольный кот Кегль радостно прыгает и играет с клубком")
                : (isEn ? "Disappointed cat Kegle sitting next to an empty bowl flicking his tail" : "Расстроенный кот Кегль сидит возле пустой миски и недовольно машет хвостом")
        )
    }

    // MARK: - Happy Scene (Jumping + Yarn Ball + Sparkles)

    private func happyScene(t: Double) -> some View {
        let jumpPhase = abs(sin(t * 4.4))
        let jumpY = -CGFloat(jumpPhase) * 20.0
        let catScaleX: CGFloat = 1.0 + CGFloat(1.0 - jumpPhase) * 0.05 - CGFloat(jumpPhase) * 0.04
        let catScaleY: CGFloat = 1.0 - CGFloat(1.0 - jumpPhase) * 0.05 + CGFloat(jumpPhase) * 0.05
        let catFrame = Int(t * 6.0) % 2

        // Yarn ball bounces in playful counter-phase next to Kegle
        let yarnBounce = abs(sin(t * 4.4 + 1.15))
        let yarnY = -CGFloat(yarnBounce) * 14.0
        let yarnX = CGFloat(sin(t * 2.2)) * 5.0
        let yarnAngle = Angle.degrees(sin(t * 4.4) * 28.0)

        let phrase = isPerfect
            ? (isEn ? "10/10!" : "10 из 10!")
            : (isEn ? "purr-fect!" : "мур-мяу!")

        return ZStack {
            // Soft celebratory ambient glow
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            (isPerfect ? BrandPalette.amber : BrandPalette.success).opacity(0.22),
                            .clear,
                        ],
                        center: .center,
                        startRadius: 8,
                        endRadius: 88
                    )
                )
                .frame(width: 176, height: 176)

            // Twinkling pixel sparkles
            sparkle(t: t, phase: 0.0, color: BrandPalette.amber)
                .offset(x: -66, y: -44)
            sparkle(t: t, phase: 1.7, color: BrandPalette.accent)
                .offset(x: 68, y: -38)
            sparkle(t: t, phase: 3.1, color: BrandPalette.success)
                .offset(x: -54, y: 12)
            sparkle(t: t, phase: 4.5, color: BrandPalette.coral)
                .offset(x: 52, y: -62)

            // Ground shadows
            Ellipse()
                .fill(Color.primary.opacity(0.12 - jumpPhase * 0.05))
                .frame(width: 74 - CGFloat(jumpPhase) * 14, height: 11)
                .offset(x: -14, y: 58)

            Ellipse()
                .fill(Color.primary.opacity(0.10 - yarnBounce * 0.04))
                .frame(width: 28 - CGFloat(yarnBounce) * 6, height: 7)
                .offset(x: 56 + yarnX, y: 59)

            // Happy jumping Kegle
            PixelSpriteCanvas(rows: Self.happyCatFrames[catFrame], palette: Self.palette)
                .frame(width: 96, height: 96)
                .scaleEffect(x: catScaleX, y: catScaleY, anchor: .bottom)
                .offset(x: -14, y: 8 + jumpY)

            // Playful yarn ball
            PixelSpriteCanvas(rows: Self.yarnBallSprite, palette: Self.palette)
                .frame(width: 30, height: 30)
                .rotationEffect(yarnAngle)
                .offset(x: 56 + yarnX, y: 42 + yarnY)

            // Speech pill
            Text(phrase)
                .font(.caption2.weight(.bold))
                .foregroundStyle(.primary)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.75))
                .offset(x: 48, y: -44 + jumpY * 0.25)
        }
    }

    // MARK: - Sad Scene (Empty Bowl + Grumpy Tail Flick)

    private func sadScene(t: Double) -> some View {
        // 4-frame irritated tail flick cycle
        let tailFrame = Int(t * 4.2) % Self.sadCatFrames.count
        // Subtle heavy sigh bob
        let sighY = CGFloat(sin(t * 2.1)) * 1.4
        // Grumpy puff pulse
        let puffPulse = 0.88 + 0.14 * sin(t * 4.0)

        return ZStack {
            // Muted cool-coral backdrop glow
            Circle()
                .fill(
                    RadialGradient(
                        colors: [BrandPalette.coral.opacity(0.14), .clear],
                        center: .center,
                        startRadius: 8,
                        endRadius: 86
                    )
                )
                .frame(width: 172, height: 172)

            // Ground shadows
            Ellipse()
                .fill(Color.primary.opacity(0.12))
                .frame(width: 82, height: 11)
                .offset(x: -20, y: 58)

            Ellipse()
                .fill(Color.primary.opacity(0.11))
                .frame(width: 44, height: 9)
                .offset(x: 54, y: 59)

            // Grumpy sitting Kegle with wagging tail
            PixelSpriteCanvas(rows: Self.sadCatFrames[tailFrame], palette: Self.palette)
                .frame(width: 108, height: 92)
                .offset(x: -20, y: 12 + sighY)

            // Empty food bowl next to Kegle
            PixelSpriteCanvas(rows: Self.emptyBowlSprite, palette: Self.palette)
                .frame(width: 44, height: 28)
                .offset(x: 54, y: 44)

            // Tiny pixel grumpy puff above ear
            PixelSpriteCanvas(rows: Self.grumpyMarkSprite, palette: Self.palette)
                .frame(width: 18, height: 18)
                .scaleEffect(CGFloat(puffPulse))
                .offset(x: -60, y: -26 + sighY)

            // Speech pill
            Text(isEn ? "empty bowl..." : "миска пуста...")
                .font(.caption2.weight(.bold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(Color.primary.opacity(0.10), lineWidth: 0.75))
                .offset(x: 44, y: -38 + sighY * 0.5)
        }
    }

    private func sparkle(t: Double, phase: Double, color: Color) -> some View {
        let wave = (sin(t * 3.6 + phase) + 1.0) / 2.0
        let scale = 0.55 + 0.6 * wave
        return PixelSpriteCanvas(rows: Self.sparkleSprite, palette: ["*": color])
            .frame(width: 14, height: 14)
            .scaleEffect(CGFloat(scale))
            .opacity(0.35 + 0.65 * wave)
    }

    // MARK: - Pixel Palette

    private static let palette: [Character: Color] = [
        "K": Color(red: 0.12, green: 0.13, blue: 0.16), // Outline / eyes / mouth
        "W": .white,                                    // Fur
        "O": Color(red: 0.96, green: 0.56, blue: 0.16), // Inner ears / nose
        "S": Color(red: 0.58, green: 0.64, blue: 0.72), // Whiskers / bowl metal
        "R": Color(red: 0.94, green: 0.34, blue: 0.32), // Collar / yarn / grumpy mark
        "G": Color(red: 0.98, green: 0.78, blue: 0.22), // Collar bell / highlight
        "P": Color(red: 0.98, green: 0.62, blue: 0.68), // Rosy cheeks / yarn highlight
        "B": Color(red: 0.35, green: 0.52, blue: 0.78), // Bowl body
        "D": Color(red: 0.22, green: 0.26, blue: 0.34), // Bowl empty interior shadow
    ]

    // MARK: - Happy Kegle Frames (24x24)

    private static let happyHead: [String] = [
        "....K..............K....",
        "...KOK............KOK...",
        "...KOOK..........KOOK...",
        "..KKOOOKKKKKKKKKKOOOKK..",
        "..KWWWWWWWWWWWWWWWWWWK..",
        "..KWWWKWWWWWWWWWWKWWWK..",
        ".SKWWK.KWWWWWWWWK.KWWKS.", // Happy ^ ^ eyes!
        ".SKWWPWWWWWOOWWWWWPWWKS.", // Rosy cheeks + orange nose
        "..KWWWWWWWKWWKWWWWWWWK..", // Happy w smile
        "...KKWWWWWWKKWWWWWWKK...",
        ".....KKRGRGRGRGRGKK.....",
    ]

    // Frame 0: Paws raised up in joy, tail curled right
    private static let happyBody0: [String] = [
        "..KKK.KWWWWWWWWWWK.KKK..",
        ".KWWWKWWWWWWWWWWWWKWWWK.",
        ".KWWWKWWWWWWWWWWWWKWWWK.",
        "..KKK.KWWWWWWWWWWK.KKK..",
        "......KWWWWWWWWWWK..K...",
        "......KWWWWWWWWWWK.KWK..",
        "......KWWWWWWWWWWKKWWK..",
        "......KWWWWWWWWWWKWWK...",
        ".....KWWWKWWWWKWWWK.....",
        "....KWWWK.KKKK.KWWWK....",
        "....KKKK........KKKK....",
        "........................",
        "........................",
    ]

    // Frame 1: Paws slightly lower batting air, tail flicked high right
    private static let happyBody1: [String] = [
        "......KWWWWWWWWWWK......",
        "...KKKWWWWWWWWWWWWKKK...",
        "..KWWWKWWWWWWWWWWKWWWK..",
        "..KWWWKWWWWWWWWWWKWWWK..",
        "...KKKWWWWWWWWWWWWKKK.K.",
        "......KWWWWWWWWWWK...KWK",
        "......KWWWWWWWWWWK..KWK.",
        "......KWWWWWWWWWWKKWWK..",
        "......KWWWKWWKWWWK.KK...",
        "......KWWWK..KWWWK......",
        "......KKKK....KKKK......",
        "........................",
        "........................",
    ]

    private static let happyCatFrames: [[String]] = [
        happyHead + happyBody0,
        happyHead + happyBody1,
    ]

    // MARK: - Sad / Grumpy Kegle Frames (27x23)

    private static let sadHead: [String] = [
        "...........................",
        ".....KK............KK......", // Flattened droopy ears
        "....KOOK..........KOOK.....",
        "...KKOOOKKKKKKKKKKOOOKK....",
        "...KWWWWWWWWWWWWWWWWWWK....",
        "...KWWWWWWWWWWWWWWWWWWK....",
        "..SKWWKKKKWWWWWWKKKKWWKS...", // Unimpressed half-lidded eyes
        "..SKWWKWWKWWOOOWKWWKWWKS...",
        "...KWWWWWWWWWWWWWWWWWWK....",
        "....KWWWWWWKKKKWWWWWWK.....", // Grumpy frown
        ".....KKWWWKWWWWKWWWKK......",
        ".......KKRGRGRGRGKK........",
    ]

    // Frame 0: Tail curled low to the left
    private static let sadBody0: [String] = [
        "......KWWWWWWWWWWWWK.......",
        ".....KWWWWWWWWWWWWWWK......",
        ".....KWWWWWWWWWWWWWWK......",
        ".....KWWWWWWWWWWWWWWK......",
        "..KK.KWWWWWWWWWWWWWWK......",
        ".KWWKKWWWWWWWWWWWWWWK......",
        ".KWWKKWWWWWWWWWWWWWWK......",
        "..KKKWWKWWWWWWWWWWKWWK.....",
        "....KWWKWWWWWWWWWWKWWK.....",
        "....KKKKWWWWWWWWWWKKKK.....",
        "........KKKKKKKKKK.........",
    ]

    // Frame 1: Tail lifted mid-left in annoyance
    private static let sadBody1: [String] = [
        "......KWWWWWWWWWWWWK.......",
        ".KK..KWWWWWWWWWWWWWWK......",
        "KWWK.KWWWWWWWWWWWWWWK......",
        ".KWKKWWWWWWWWWWWWWWWK......",
        "..KK.KWWWWWWWWWWWWWWK......",
        ".....KWWWWWWWWWWWWWWK......",
        ".....KWWWWWWWWWWWWWWK......",
        "....KWWKWWWWWWWWWWKWWK.....",
        "....KWWKWWWWWWWWWWKWWK.....",
        "....KKKKWWWWWWWWWWKKKK.....",
        "........KKKKKKKKKK.........",
    ]

    // Frame 2: Tail thumping flat to the left
    private static let sadBody2: [String] = [
        "......KWWWWWWWWWWWWK.......",
        ".....KWWWWWWWWWWWWWWK......",
        ".....KWWWWWWWWWWWWWWK......",
        ".....KWWWWWWWWWWWWWWK......",
        ".....KWWWWWWWWWWWWWWK......",
        ".....KWWWWWWWWWWWWWWK......",
        "KKK..KWWWWWWWWWWWWWWK......",
        "KWWKKWWKWWWWWWWWWWKWWK.....",
        ".KKKWWWKWWWWWWWWWWKWWK.....",
        "....KKKKWWWWWWWWWWKKKK.....",
        "........KKKKKKKKKK.........",
    ]

    // Frame 3: Tail flicked up-right behind back
    private static let sadBody3: [String] = [
        "......KWWWWWWWWWWWWK...KK..",
        ".....KWWWWWWWWWWWWWWK.KWWK.",
        ".....KWWWWWWWWWWWWWWK.KWK..",
        ".....KWWWWWWWWWWWWWWKKWK...",
        ".....KWWWWWWWWWWWWWWKKK....",
        ".....KWWWWWWWWWWWWWWK......",
        ".....KWWWWWWWWWWWWWWK......",
        "....KWWKWWWWWWWWWWKWWK.....",
        "....KWWKWWWWWWWWWWKWWK.....",
        "....KKKKWWWWWWWWWWKKKK.....",
        "........KKKKKKKKKK.........",
    ]

    private static let sadCatFrames: [[String]] = [
        sadHead + sadBody0,
        sadHead + sadBody1,
        sadHead + sadBody2,
        sadHead + sadBody3,
    ]

    // MARK: - Props (Yarn Ball, Empty Bowl, Grumpy Mark, Sparkle)

    private static let yarnBallSprite: [String] = [
        "...KKKK...",
        "..KPRRRK..",
        ".KPRRKRRK.",
        "KPRKRRRPRK",
        "KRKRRRKPRK",
        "KRRKRRKRRK",
        "KRRRKRRKRK",
        ".KRRRRKRK.",
        "..KRRRRK..",
        "...KKKK...",
    ]

    private static let emptyBowlSprite: [String] = [
        "..KKKKKKKKKKK..",
        ".KSSSSSSSSSSSK.",
        "KSDDDDDDDDDDDSK",
        "KSDDDDDDDDDDDSK",
        "KBBBBBBBBBBBBBK",
        "KBBBBBWWBBBBBBK",
        "KBBBBBBBBBBBBBK",
        ".KBBBBBBBBBBBK.",
        "..KKKKKKKKKKK..",
    ]

    private static let grumpyMarkSprite: [String] = [
        ".R...R.",
        "..R.R..",
        "R.....R",
        "..R.R..",
        ".R...R.",
    ]

    private static let sparkleSprite: [String] = [
        "..*..",
        "..*..",
        "*****",
        "..*..",
        "..*..",
    ]
}

/// Crisp integer-grid pixel sprite renderer.
private struct PixelSpriteCanvas: View {
    let rows: [String]
    let palette: [Character: Color]

    var body: some View {
        Canvas { context, size in
            let rowCount = max(1, rows.count)
            let colCount = max(1, rows.first?.count ?? 1)
            let cellW = size.width / CGFloat(colCount)
            let cellH = size.height / CGFloat(rowCount)

            for (y, row) in rows.enumerated() {
                for (x, ch) in row.enumerated() {
                    guard let color = palette[ch] else { continue }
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
    }
}

import SwiftUI

/// Animated Molti cel-animation reaction stage for the Quiz Summary screen.
/// Adapts mood, ambient glow, and speech pill across all 4 result tiers.
struct KeglResultScene: View {
    let isSuccess: Bool
    let isPerfect: Bool
    var pct: Int? = nil

    @Environment(\.locale) private var locale

    private var isEn: Bool {
        locale.language.languageCode?.identifier == "en"
    }

    private var resolvedPct: Int {
        if let pct { return pct }
        if isPerfect { return 100 }
        return isSuccess ? 80 : 35
    }

    private var mood: MoltiMood {
        if isPerfect || resolvedPct >= 90 { return .celebrate }
        if resolvedPct >= 70 { return .happy }
        if resolvedPct >= 50 { return .thinking }
        return .sad
    }

    private var glowColor: Color {
        if isPerfect || resolvedPct >= 90 { return BrandPalette.amber }
        if resolvedPct >= 70 { return BrandPalette.success }
        if resolvedPct >= 50 { return BrandPalette.indigo }
        return BrandPalette.coral
    }

    private var phrase: String {
        if isPerfect { return isEn ? "10/10!" : "10 из 10!" }
        if resolvedPct >= 90 { return isEn ? "nailed it!" : "огонь!" }
        if resolvedPct >= 70 { return isEn ? "nice!" : "класс!" }
        if resolvedPct >= 50 { return isEn ? "almost!" : "почти!" }
        return isEn ? "rematch?" : "реванш?"
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [glowColor.opacity(0.24), .clear],
                        center: .center,
                        startRadius: 10,
                        endRadius: 88
                    )
                )
                .frame(width: 176, height: 176)

            MoltiView(mood: mood, size: 126, interactive: true)
                .offset(y: 4)

            Text(phrase)
                .font(.caption2.weight(.bold))
                .foregroundStyle(.primary)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(glowColor.opacity(0.32), lineWidth: 0.9))
                .offset(x: 62, y: -46)
        }
        .frame(height: 164)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            isEn
                ? "Molti reacting to your result: \(phrase)"
                : "Мольти реагирует на результат: \(phrase)"
        )
    }
}

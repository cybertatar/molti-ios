import SwiftUI
import UIKit

enum BrandPalette {
    /// WCAG 2.2 AA adaptive colors (≥ 4.5:1 on light and dark backgrounds)
    static let accent = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.36, green: 0.61, blue: 1.00, alpha: 1) // #5C9CFF (6.9:1 on #1C1C1E)
            : UIColor(red: 0.15, green: 0.39, blue: 0.92, alpha: 1) // #2563EB (5.17:1 on #FFFFFF)
    })
    static let mint = accent
    static let success = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.20, green: 0.83, blue: 0.60, alpha: 1) // #34D399
            : UIColor(red: 0.08, green: 0.50, blue: 0.24, alpha: 1) // #15803D (5.1:1 on #FFFFFF)
    })
    static let indigo = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.51, green: 0.55, blue: 0.97, alpha: 1)
            : UIColor(red: 0.31, green: 0.27, blue: 0.90, alpha: 1)
    })
    static let coral = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.97, green: 0.44, blue: 0.44, alpha: 1) // #F87171
            : UIColor(red: 0.86, green: 0.15, blue: 0.15, alpha: 1) // #DC2626 (4.8:1 on #FFFFFF)
    })
    static let amber = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.98, green: 0.72, blue: 0.20, alpha: 1)
            : UIColor(red: 0.71, green: 0.33, blue: 0.04, alpha: 1) // #B45309 (5.0:1 on #FFFFFF)
    })
    static let ice = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 1)
            : UIColor(red: 0.01, green: 0.41, blue: 0.63, alpha: 1) // #0369A1 (5.9:1 on #FFFFFF)
    })
    static let ink = Color.primary
}

enum AppFont {
    /// Dynamic Type–friendly semantic typography scale
    static let heroMetric = Font.system(.title, design: .rounded, weight: .bold)
    static let metric = Font.system(.title2, design: .rounded, weight: .bold)
    static let sectionTitle = Font.system(.title3, design: .default, weight: .bold)
    static let cardTitle = Font.system(.headline, design: .default, weight: .semibold)
    static let body = Font.system(.subheadline, design: .default, weight: .regular)
    static let caption = Font.system(.footnote, design: .default, weight: .regular)
    static let eyebrow = Font.system(.caption2, design: .default, weight: .semibold)
}

@MainActor
enum Haptics {
    static func tap() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func select() {
        UISelectionFeedbackGenerator().selectionChanged()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func error() {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }

    static func milestone() {
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
    }
}

struct AdaptiveGlassContainer<Content: View>: View {
    let spacing: CGFloat
    @ViewBuilder let content: () -> Content

    init(spacing: CGFloat = 12, @ViewBuilder content: @escaping () -> Content) {
        self.spacing = spacing
        self.content = content
    }

    var body: some View {
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: spacing) {
                content()
            }
        } else {
            content()
        }
    }
}

/// Clean Apple HIG content surface: crisp semantic background, hairline border, subtle depth.
/// Reserves Liquid Glass for navigation bars, toolbars, primary CTAs, and floating pills.
struct SurfaceCardModifier: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    let cornerRadius: CGFloat
    let tint: Color?

    func body(content: Content) -> some View {
        content
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color(.secondarySystemGroupedBackground))
                    .overlay {
                        if let tint {
                            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                                .fill(tint.opacity(scheme == .dark ? 0.12 : 0.07))
                        }
                    }
            }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        (tint ?? Color.primary).opacity(
                            tint != nil
                                ? (scheme == .dark ? 0.28 : 0.18)
                                : (scheme == .dark ? 0.10 : 0.06)
                        ),
                        lineWidth: 0.75
                    )
            }
            .shadow(
                color: Color.black.opacity(scheme == .dark ? 0.0 : 0.035),
                radius: 10,
                x: 0,
                y: 3
            )
    }
}

extension View {
    func surfaceCard(cornerRadius: CGFloat = 20, tint: Color? = nil) -> some View {
        modifier(SurfaceCardModifier(cornerRadius: cornerRadius, tint: tint))
    }

    /// Backwards-compatible alias used across content screens: uses crisp HIG surfaces
    /// so text contrast and visual hierarchy stay razor-sharp.
    func glassCard(cornerRadius: CGFloat = 20, tint: Color? = nil, interactive: Bool = false) -> some View {
        modifier(SurfaceCardModifier(cornerRadius: cornerRadius, tint: tint))
    }

    @ViewBuilder
    func glassPill(tint: Color? = nil, interactive: Bool = false) -> some View {
        if #available(iOS 26.0, *) {
            if let tint {
                if interactive {
                    self.glassEffect(.regular.tint(tint.opacity(0.22)).interactive(), in: .capsule)
                } else {
                    self.glassEffect(.regular.tint(tint.opacity(0.18)), in: .capsule)
                }
            } else if interactive {
                self.glassEffect(.regular.interactive(), in: .capsule)
            } else {
                self.glassEffect(.regular, in: .capsule)
            }
        } else {
            self
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder((tint ?? .primary).opacity(0.12), lineWidth: 0.75))
        }
    }

    @ViewBuilder
    func adaptiveGlassButton(prominent: Bool = false) -> some View {
        if #available(iOS 26.0, *) {
            if prominent {
                self.buttonStyle(.glassProminent)
            } else {
                self.buttonStyle(.glass)
            }
        } else {
            if prominent {
                self.buttonStyle(.borderedProminent)
            } else {
                self.buttonStyle(.bordered)
            }
        }
    }
}

struct AmbientBackdrop: View {
    var body: some View {
        Color(.systemGroupedBackground)
            .ignoresSafeArea()
    }
}

/// Renders inline **bold** markdown spans cleanly in SwiftUI Text.
func markdownText(_ raw: String) -> Text {
    if let attr = try? AttributedString(markdown: raw) {
        return Text(attr)
    }
    return Text(raw)
}

/// Russian pluralization helper: 1 день, 2 дня, 5 дней.
func pluralRu(_ n: Int, _ one: String, _ few: String, _ many: String) -> String {
    let mod100 = abs(n) % 100
    let mod10 = abs(n) % 10
    if mod100 >= 11 && mod100 <= 14 { return many }
    if mod10 == 1 { return one }
    if mod10 >= 2 && mod10 <= 4 { return few }
    return many
}

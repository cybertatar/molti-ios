import SwiftUI
import UXTrainerCore

// MARK: - Custom Collectible Medal Shapes (Apple Fitness Inspired)

private struct HexagonMedalShape: Shape {
    func path(in rect: CGRect) -> Path {
        let cx = rect.midX
        let cy = rect.midY
        let r = min(rect.width, rect.height) * 0.49
        let corner: CGFloat = r * 0.16
        var pts: [CGPoint] = []
        for i in 0..<6 {
            let angle = (Double(i) * 60.0 - 90.0) * .pi / 180.0
            pts.append(CGPoint(x: cx + cos(angle) * r, y: cy + sin(angle) * r))
        }
        var path = Path()
        for i in 0..<6 {
            let prev = pts[(i + 5) % 6]
            let curr = pts[i]
            let next = pts[(i + 1) % 6]
            let v1 = CGPoint(x: prev.x - curr.x, y: prev.y - curr.y)
            let v2 = CGPoint(x: next.x - curr.x, y: next.y - curr.y)
            let l1 = hypot(v1.x, v1.y)
            let l2 = hypot(v2.x, v2.y)
            let p1 = CGPoint(x: curr.x + v1.x / l1 * corner, y: curr.y + v1.y / l1 * corner)
            let p2 = CGPoint(x: curr.x + v2.x / l2 * corner, y: curr.y + v2.y / l2 * corner)
            if i == 0 {
                path.move(to: p1)
            } else {
                path.addLine(to: p1)
            }
            path.addQuadCurve(to: p2, control: curr)
        }
        path.closeSubpath()
        return path
    }
}

private struct ShieldMedalShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        var p = Path()
        p.move(to: CGPoint(x: w * 0.50, y: h * 0.04))
        p.addCurve(
            to: CGPoint(x: w * 0.92, y: h * 0.22),
            control1: CGPoint(x: w * 0.72, y: h * 0.04),
            control2: CGPoint(x: w * 0.88, y: h * 0.12)
        )
        p.addLine(to: CGPoint(x: w * 0.90, y: h * 0.56))
        p.addCurve(
            to: CGPoint(x: w * 0.50, y: h * 0.96),
            control1: CGPoint(x: w * 0.88, y: h * 0.78),
            control2: CGPoint(x: w * 0.66, y: h * 0.91)
        )
        p.addCurve(
            to: CGPoint(x: w * 0.10, y: h * 0.56),
            control1: CGPoint(x: w * 0.34, y: h * 0.91),
            control2: CGPoint(x: w * 0.12, y: h * 0.78)
        )
        p.addLine(to: CGPoint(x: w * 0.08, y: h * 0.22))
        p.addCurve(
            to: CGPoint(x: w * 0.50, y: h * 0.04),
            control1: CGPoint(x: w * 0.12, y: h * 0.12),
            control2: CGPoint(x: w * 0.28, y: h * 0.04)
        )
        p.closeSubpath()
        return p
    }
}

// MARK: - Collectible Metallic Medal Badge

struct AwardMedalBadge: View {
    let award: Achievement
    var size: CGFloat = 68
    var sheenOffset: CGFloat = 0

    @Environment(\.colorScheme) private var colorScheme

    private var gradientColors: [Color] {
        switch award.tone {
        case .amber:
            return [Color(red: 1.0, green: 0.82, blue: 0.26), Color(red: 0.95, green: 0.50, blue: 0.06)]
        case .success:
            return [Color(red: 0.24, green: 0.90, blue: 0.58), Color(red: 0.05, green: 0.58, blue: 0.38)]
        case .accent:
            return [Color(red: 0.42, green: 0.74, blue: 1.0), Color(red: 0.14, green: 0.38, blue: 0.92)]
        case .indigo:
            return [Color(red: 0.68, green: 0.56, blue: 1.0), Color(red: 0.32, green: 0.24, blue: 0.86)]
        case .coral:
            return [Color(red: 1.0, green: 0.52, blue: 0.42), Color(red: 0.84, green: 0.18, blue: 0.26)]
        }
    }

    private var accentColor: Color {
        gradientColors.first ?? BrandPalette.accent
    }

    private var isHexagon: Bool {
        award.id.hasPrefix("streak_") || award.id == "theory_exam"
    }

    private var isShield: Bool {
        award.id.hasPrefix("perfect_")
    }

    var body: some View {
        ZStack {
            // Subtle colored halo for unlocked medals
            if award.isUnlocked {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [accentColor.opacity(0.38), .clear],
                            center: .center,
                            startRadius: size * 0.12,
                            endRadius: size * 0.62
                        )
                    )
                    .frame(width: size * 1.18, height: size * 1.18)
            }

            // Progress arc ring around locked medals that have partial progress
            if !award.isUnlocked && award.progress > 0 {
                Circle()
                    .trim(from: 0, to: award.progress)
                    .stroke(
                        accentColor.opacity(0.75),
                        style: StrokeStyle(lineWidth: max(2.2, size * 0.036), lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(width: size + 7, height: size + 7)
            }

            medalBody
                .frame(width: size, height: size)
        }
    }

    @ViewBuilder
    private var medalBody: some View {
        if isHexagon {
            styledMedal(shape: HexagonMedalShape())
        } else if isShield {
            styledMedal(shape: ShieldMedalShape())
        } else {
            styledMedal(shape: Circle())
        }
    }

    private func styledMedal<S: Shape>(shape: S) -> some View {
        ZStack {
            if award.isUnlocked {
                // Rich metallic base gradient
                shape
                    .fill(
                        LinearGradient(
                            colors: gradientColors,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                // Inner engraved ring
                shape
                    .stroke(Color.white.opacity(0.45), lineWidth: max(1.5, size * 0.032))
                    .padding(size * 0.07)

                // Top specular glass highlight
                shape
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.42), Color.white.opacity(0.05), .clear],
                            startPoint: UnitPoint(x: 0.2 + sheenOffset * 0.3, y: 0.0),
                            endPoint: UnitPoint(x: 0.8 + sheenOffset * 0.3, y: 0.72)
                        )
                    )

                // Outer crisp metallic rim
                shape
                    .stroke(
                        LinearGradient(
                            colors: [Color.white.opacity(0.75), Color.black.opacity(0.22)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: max(1.5, size * 0.028)
                    )

                // Embossed icon
                Image(systemName: award.icon)
                    .font(.system(size: size * 0.38, weight: .bold))
                    .foregroundStyle(.white)
                    .shadow(color: Color.black.opacity(0.28), radius: 2, y: 1.5)
            } else {
                // Locked obsidian / brushed titanium trophy silhouette with subtle tint hint
                shape
                    .fill(
                        LinearGradient(
                            colors: colorScheme == .dark
                                ? [Color(red: 0.20, green: 0.21, blue: 0.25), Color(red: 0.11, green: 0.12, blue: 0.15)]
                                : [Color(red: 0.90, green: 0.91, blue: 0.94), Color(red: 0.82, green: 0.84, blue: 0.88)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                // Engraved inner ring with hint of the medal's future color
                shape
                    .stroke(accentColor.opacity(colorScheme == .dark ? 0.28 : 0.32), lineWidth: max(1.2, size * 0.025))
                    .padding(size * 0.08)

                // Subtle rim bevel
                shape
                    .stroke(
                        LinearGradient(
                            colors: [Color.white.opacity(colorScheme == .dark ? 0.18 : 0.75), Color.black.opacity(0.14)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: max(1.2, size * 0.022)
                    )

                Image(systemName: award.icon)
                    .font(.system(size: size * 0.35, weight: .semibold))
                    .foregroundStyle(accentColor.opacity(colorScheme == .dark ? 0.45 : 0.55))
            }
        }
        .shadow(
            color: award.isUnlocked ? accentColor.opacity(0.32) : Color.black.opacity(colorScheme == .dark ? 0.35 : 0.08),
            radius: award.isUnlocked ? 10 : 5,
            y: 4
        )
    }
}

// MARK: - Interactive 3D Medal Detail Sheet (Drag to Tilt!)

struct AwardDetailSheet: View {
    let award: Achievement
    let lang: String
    @Environment(\.dismiss) private var dismiss
    @State private var dragTilt: CGSize = .zero

    private var isEn: Bool { lang == "en" }

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientBackdrop()

                VStack(spacing: 22) {
                    Spacer(minLength: 10)

                    // Interactive 3D tiltable trophy medal
                    AwardMedalBadge(
                        award: award,
                        size: 148,
                        sheenOffset: dragTilt.width / 120.0
                    )
                    .rotation3DEffect(
                        .degrees(Double(dragTilt.width / 6.5)),
                        axis: (x: 0, y: 1, z: 0),
                        perspective: 0.65
                    )
                    .rotation3DEffect(
                        .degrees(Double(-dragTilt.height / 6.5)),
                        axis: (x: 1, y: 0, z: 0),
                        perspective: 0.65
                    )
                    .gesture(
                        DragGesture()
                            .onChanged { val in
                                dragTilt = CGSize(
                                    width: max(-120, min(120, val.translation.width)),
                                    height: max(-120, min(120, val.translation.height))
                                )
                            }
                            .onEnded { _ in
                                withAnimation(.spring(response: 0.45, dampingFraction: 0.62)) {
                                    dragTilt = .zero
                                }
                            }
                    )

                    Text(isEn ? "Drag medal to inspect" : "Покрути награду пальцем")
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                    VStack(spacing: 8) {
                        Text(award.title)
                            .font(.title2.weight(.bold))
                            .multilineTextAlignment(.center)

                        Text(award.description)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, 24)

                    // Progress / Unlocked status pill
                    if award.isUnlocked {
                        Label(
                            isEn ? "Unlocked" : "Награда получена",
                            systemImage: "checkmark.seal.fill"
                        )
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(BrandPalette.success)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 9)
                        .background(BrandPalette.success.opacity(0.14), in: Capsule())
                    } else {
                        VStack(spacing: 8) {
                            HStack {
                                Text(isEn ? "Progress" : "Прогресс")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text("\(award.current) / \(award.target)")
                                    .font(.caption.weight(.bold).monospacedDigit())
                                    .foregroundStyle(.primary)
                            }
                            ProgressView(value: award.progress)
                                .tint(BrandPalette.accent)
                        }
                        .padding(14)
                        .surfaceCard(cornerRadius: 18)
                        .padding(.horizontal, 24)
                    }

                    Spacer()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.subheadline.weight(.semibold))
                    }
                    .accessibilityLabel(isEn ? "Close" : "Закрыть")
                }
            }
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }
}

// MARK: - Full Trophy Case Gallery (3-Column Apple Fitness Grid)

struct AwardsGalleryView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedAward: Achievement? = nil

    private let columns = [
        GridItem(.flexible(), spacing: 12, alignment: .top),
        GridItem(.flexible(), spacing: 12, alignment: .top),
        GridItem(.flexible(), spacing: 12, alignment: .top),
    ]

    var body: some View {
        let awards = appState.achievements
        let unlocked = awards.filter(\.isUnlocked)

        ZStack {
            AmbientBackdrop()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Summary banner
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(appState.tr(
                                "Открыто \(unlocked.count) из \(awards.count)",
                                "Unlocked \(unlocked.count) of \(awards.count)"
                            ))
                            .font(.headline.weight(.bold))
                            Text(appState.tr(
                                "Нажми на любую медаль, чтобы рассмотреть её в 3D.",
                                "Tap any medal to inspect it in 3D."
                            ))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .padding(14)
                    .surfaceCard(cornerRadius: 18)

                    LazyVGrid(columns: columns, spacing: 20) {
                        ForEach(awards) { award in
                            Button {
                                Haptics.select()
                                selectedAward = award
                            } label: {
                                VStack(spacing: 8) {
                                    AwardMedalBadge(award: award, size: 74)
                                    Text(award.title)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(award.isUnlocked ? .primary : .secondary)
                                        .multilineTextAlignment(.center)
                                        .lineLimit(2)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.top, 4)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .scrollIndicators(.hidden)
        }
        .navigationTitle(appState.tr("Награды", "Awards"))
        .navigationBarTitleDisplayMode(.large)
        .sheet(item: $selectedAward) { award in
            AwardDetailSheet(award: award, lang: appState.lang)
        }
    }
}

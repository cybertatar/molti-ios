import SwiftUI
import UIKit
import UXTrainerCore

// MARK: - Native UIKit Share Sheet Wrapper

struct ShareSheetView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

@MainActor
enum ShareCardRenderer {
    static func render<V: View>(_ view: V, scale: CGFloat = 3.0) -> UIImage? {
        let renderer = ImageRenderer(content: view)
        renderer.scale = scale
        return renderer.uiImage
    }
}

// MARK: - 1. Quiz Result Share Card (Points #4 & #9)

struct QuizResultShareCard: View {
    let userName: String
    let avatarKey: String
    let customAvatar: UIImage?
    let modeTitle: String
    let correct: Int
    let total: Int
    let pct: Int
    let grade: QuizGrade
    let streakDays: Int
    let lang: String

    private var isEn: Bool { lang == "en" }

    private var gradeColor: Color {
        switch grade {
        case .excellent: Color(red: 0.16, green: 0.78, blue: 0.48)
        case .good: Color(red: 0.36, green: 0.61, blue: 1.0)
        case .fair: Color(red: 0.98, green: 0.66, blue: 0.16)
        case .poor: Color(red: 0.96, green: 0.36, blue: 0.34)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            // Brand top bar
            HStack {
                HStack(spacing: 8) {
                    Image("KeglMint")
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 28, height: 28)
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    Text(isEn ? "UX Trainer" : "UX-тренажёр")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                }

                Spacer()

                Text(grade.title(lang: lang))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(gradeColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(gradeColor.opacity(0.18), in: Capsule())
            }

            // Center hero
            VStack(spacing: 10) {
                Text("\(pct)%")
                    .font(.system(size: 64, weight: .black, design: .rounded).monospacedDigit())
                    .foregroundStyle(.white)

                Text(modeTitle)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(Color.white.opacity(0.86))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)

                // Percentage grading bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.12))
                        Capsule()
                            .fill(gradeColor)
                            .frame(width: max(12, geo.size.width * CGFloat(pct) / 100.0))
                    }
                }
                .frame(height: 8)
                .padding(.top, 4)
            }
            .frame(maxWidth: .infinity)
            .padding(20)
            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.10), lineWidth: 1)
            )

            // Stats row
            HStack(spacing: 10) {
                shareStatBox(
                    value: "\(correct)/\(total)",
                    label: isEn ? "Correct" : "Верно"
                )
                shareStatBox(
                    value: isEn ? "\(streakDays)d" : "\(streakDays) дн.",
                    label: isEn ? "Streak" : "Стрик"
                )
                shareStatBox(
                    value: grade.rangeLabel,
                    label: isEn ? "Tier" : "Шкала"
                )
            }

            // Footer with user identity
            HStack(spacing: 10) {
                AvatarView(
                    avatarKey: avatarKey,
                    customImage: customAvatar,
                    size: 36,
                    isCircle: true
                )
                VStack(alignment: .leading, spacing: 1) {
                    Text(userName)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                    Text("@uxuitrainer_bot")
                        .font(.caption2)
                        .foregroundStyle(Color.white.opacity(0.55))
                }
                Spacer()
            }
        }
        .padding(24)
        .frame(width: 360)
        .background(
            ZStack {
                Color(red: 0.06, green: 0.07, blue: 0.11)
                RadialGradient(
                    colors: [gradeColor.opacity(0.28), .clear],
                    center: .topTrailing,
                    startRadius: 10,
                    endRadius: 240
                )
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private func shareStatBox(value: String, label: String) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.subheadline.weight(.bold).monospacedDigit())
                .foregroundStyle(.white)
            Text(label)
                .font(.caption2)
                .foregroundStyle(Color.white.opacity(0.60))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - 2. Profile Share Card (Point #5)

struct ProfileShareCard: View {
    let userName: String
    let avatarKey: String
    let customAvatar: UIImage?
    let theoryLevel: String?
    let streakDays: Int
    let bestStreak: Int
    let readLessons: Int
    let totalLessons: Int
    let accuracyPct: Int
    let unlockedAwards: [Achievement]
    let lang: String

    private var isEn: Bool { lang == "en" }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            // Header
            HStack(spacing: 14) {
                AvatarView(
                    avatarKey: avatarKey,
                    customImage: customAvatar,
                    size: 58,
                    isCircle: true
                )

                VStack(alignment: .leading, spacing: 4) {
                    Text(userName)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.white)
                    if let theoryLevel {
                        Text(theoryLevel)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color(red: 0.36, green: 0.61, blue: 1.0))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color(red: 0.36, green: 0.61, blue: 1.0).opacity(0.18), in: Capsule())
                    } else {
                        Text(isEn ? "Product Designer" : "Продуктовый дизайнер")
                            .font(.caption)
                            .foregroundStyle(Color.white.opacity(0.65))
                    }
                }
                Spacer()
            }

            // 4 core metrics
            HStack(spacing: 8) {
                profileStat(value: isEn ? "\(streakDays)d" : "\(streakDays) дн.", label: isEn ? "Streak" : "Стрик")
                profileStat(value: isEn ? "\(bestStreak)d" : "\(bestStreak) дн.", label: isEn ? "Best" : "Рекорд")
                profileStat(value: "\(readLessons)/\(totalLessons)", label: isEn ? "Lessons" : "Уроков")
                profileStat(value: "\(accuracyPct)%", label: isEn ? "Accuracy" : "Точность")
            }

            // Unlocked awards showcase
            VStack(alignment: .leading, spacing: 10) {
                Text(isEn ? "Awards (\(unlockedAwards.count))" : "Награды (\(unlockedAwards.count))")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.white.opacity(0.70))

                if unlockedAwards.isEmpty {
                    Text(isEn ? "First awards are just around the corner" : "Первые награды уже на подходе")
                        .font(.caption)
                        .foregroundStyle(Color.white.opacity(0.50))
                } else {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(unlockedAwards.prefix(6)) { award in
                            HStack(spacing: 8) {
                                Image(systemName: award.icon)
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(toneColor(award.tone))
                                    .frame(width: 26, height: 26)
                                    .background(toneColor(award.tone).opacity(0.18), in: Circle())
                                Text(award.title)
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                Spacer(minLength: 0)
                            }
                            .padding(8)
                            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                }
            }
            .padding(14)
            .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
            )

            // Brand signature
            HStack {
                Image("KeglMint")
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 24, height: 24)
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                Text(isEn ? "UX Trainer iOS" : "UX-тренажёр iOS")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                Spacer()
                Text("@uxuitrainer_bot")
                    .font(.caption2)
                    .foregroundStyle(Color.white.opacity(0.55))
            }
        }
        .padding(24)
        .frame(width: 360)
        .background(
            ZStack {
                Color(red: 0.06, green: 0.07, blue: 0.11)
                RadialGradient(
                    colors: [Color(red: 0.23, green: 0.51, blue: 0.96).opacity(0.28), .clear],
                    center: .topLeading,
                    startRadius: 10,
                    endRadius: 240
                )
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private func profileStat(value: String, label: String) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.caption.weight(.bold).monospacedDigit())
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(Color.white.opacity(0.58))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func toneColor(_ tone: AchievementTone) -> Color {
        switch tone {
        case .amber: Color(red: 0.98, green: 0.66, blue: 0.16)
        case .accent: Color(red: 0.36, green: 0.61, blue: 1.0)
        case .success: Color(red: 0.16, green: 0.78, blue: 0.48)
        case .indigo: Color(red: 0.52, green: 0.50, blue: 0.98)
        case .coral: Color(red: 0.96, green: 0.36, blue: 0.34)
        }
    }
}

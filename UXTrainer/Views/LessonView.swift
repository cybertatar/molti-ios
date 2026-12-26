import SwiftUI
import UXTrainerCore

struct LessonView: View {
    @Environment(AppState.self) private var appState
    let lesson: Lesson
    let track: Track?

    var body: some View {
        let isRead = appState.progress.readLessons.contains(lesson.id)

        ZStack {
            AmbientBackdrop()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Header
                    VStack(alignment: .leading, spacing: 8) {
                        if let track {
                            HStack(spacing: 8) {
                                Text("\(track.emoji) \(track.title)")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(BrandPalette.mint)
                                Spacer()
                                Label("\(lesson.readingMinutes) \(appState.tr("мин", "min"))", systemImage: "clock")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Text(lesson.title)
                            .font(.title2.weight(.bold))
                        Text(lesson.description)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassCard(cornerRadius: 22)

                    // Lesson Blocks
                    ForEach(Array(lesson.blocks.enumerated()), id: \.offset) { _, block in
                        blockView(block)
                    }

                    // Takeaways
                    if !lesson.takeaways.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Label(appState.tr("Запомни главное", "Key takeaways"), systemImage: "sparkles")
                                .font(.headline)
                                .foregroundStyle(BrandPalette.mint)

                            ForEach(lesson.takeaways, id: \.self) { point in
                                HStack(alignment: .top, spacing: 10) {
                                    Circle()
                                        .fill(BrandPalette.mint)
                                        .frame(width: 6, height: 6)
                                        .padding(.top, 7)
                                    markdownText(point)
                                        .font(.subheadline)
                                }
                            }
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .glassCard(cornerRadius: 20, tint: BrandPalette.mint)
                    }

                    // Primary Sources
                    if !lesson.sources.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(appState.tr("Первоисточники", "Primary sources"))
                                .font(.headline)
                            ForEach(lesson.sources) { source in
                                if let url = URL(string: source.url) {
                                    Link(destination: url) {
                                        HStack(spacing: 10) {
                                            Image(systemName: "book.closed.fill")
                                                .font(.subheadline)
                                                .foregroundStyle(BrandPalette.accent)
                                            Text(source.title)
                                                .font(.subheadline.weight(.medium))
                                                .foregroundStyle(.primary)
                                                .multilineTextAlignment(.leading)
                                            Spacer()
                                            Image(systemName: "arrow.up.right")
                                                .font(.caption.weight(.semibold))
                                                .foregroundStyle(.secondary)
                                        }
                                        .padding(12)
                                        .frame(minHeight: 44)
                                        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                        .surfaceCard(cornerRadius: 16)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    // Actions
                    AdaptiveGlassContainer(spacing: 12) {
                        VStack(spacing: 10) {
                            if !lesson.practice.isEmpty {
                                Button {
                                    Task { await appState.markLessonRead(lesson.id) }
                                    appState.startLessonPractice(lesson)
                                } label: {
                                    Label(
                                        appState.tr(
                                            "Закрепить на практике (\(lesson.practice.count) вопр.)",
                                            "Practice this lesson (\(lesson.practice.count) Qs)"
                                        ),
                                        systemImage: "bolt.fill"
                                    )
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 6)
                                }
                                .adaptiveGlassButton(prominent: true)
                                .tint(BrandPalette.mint)
                            }

                            Button {
                                Task { await appState.toggleLessonRead(lesson.id) }
                            } label: {
                                Label(
                                    isRead
                                        ? appState.tr("Урок прочитан", "Lesson completed")
                                        : appState.tr("Отметить прочитанным", "Mark as read"),
                                    systemImage: isRead ? "checkmark.circle.fill" : "circle"
                                )
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                            }
                            .adaptiveGlassButton(prominent: false)
                        }
                    }
                    .padding(.top, 6)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .scrollIndicators(.hidden)
            .dynamicIslandKeglOverscroll()
        }
        .navigationTitle(appState.tr("Урок", "Lesson"))
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func blockView(_ block: LessonBlock) -> some View {
        switch block {
        case .heading(let text):
            Text(text)
                .font(.title3.weight(.bold))
                .padding(.top, 6)

        case .paragraph(let text):
            markdownText(text)
                .font(.body)
                .lineSpacing(4)

        case .list(let items):
            VStack(alignment: .leading, spacing: 8) {
                ForEach(items, id: \.self) { item in
                    HStack(alignment: .top, spacing: 8) {
                        Circle()
                            .fill(BrandPalette.mint)
                            .frame(width: 6, height: 6)
                            .padding(.top, 7)
                        markdownText(item)
                            .font(.body)
                            .lineSpacing(3)
                    }
                }
            }
            .padding(.leading, 4)

        case .life(let text):
            VStack(alignment: .leading, spacing: 6) {
                Label(appState.tr("Пример из жизни", "Real-world example"), systemImage: "lightbulb.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(BrandPalette.amber)
                markdownText(text)
                    .font(.subheadline)
                    .lineSpacing(3)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard(cornerRadius: 18, tint: BrandPalette.amber)

        case .term(let term, let text):
            VStack(alignment: .leading, spacing: 4) {
                Text(term)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(BrandPalette.indigo)
                markdownText(text)
                    .font(.subheadline)
                    .lineSpacing(3)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard(cornerRadius: 18, tint: BrandPalette.indigo)

        case .think(let question, let answer):
            ThinkBlockCard(question: question, answer: answer, lang: appState.lang)

        case .image(let key, let caption):
            VStack(alignment: .leading, spacing: 8) {
                if let ill = appState.content?.illustrations[key] {
                    IllustrationView(illustration: ill)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                if !caption.isEmpty {
                    Text(caption)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(12)
            .surfaceCard(cornerRadius: 22)

        case .compare(let bad, let good, let caption):
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 10) {
                    VStack(spacing: 6) {
                        Text(appState.tr("Так себе", "Avoid"))
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(BrandPalette.coral)
                        if let ill = appState.content?.illustrations[bad] {
                            IllustrationView(illustration: ill)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                    }
                    .frame(maxWidth: .infinity)

                    VStack(spacing: 6) {
                        Text(appState.tr("Лучше", "Better"))
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(BrandPalette.success)
                        if let ill = appState.content?.illustrations[good] {
                            IllustrationView(illustration: ill)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                if !caption.isEmpty {
                    Text(caption)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(12)
            .surfaceCard(cornerRadius: 22)
        }
    }
}

private struct ThinkBlockCard: View {
    let question: String
    let answer: String
    let lang: String

    @State private var revealed = false

    private func tr(_ ru: String, _ en: String) -> String {
        lang == "en" ? en : ru
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(tr("На подумать", "Pause & think"), systemImage: "brain.head.profile")
                .font(.caption.weight(.bold))
                .foregroundStyle(BrandPalette.accent)

            markdownText(question)
                .font(.subheadline.weight(.medium))
                .lineSpacing(3)

            Button {
                Haptics.tap()
                withAnimation(.snappy(duration: 0.25)) {
                    revealed.toggle()
                }
            } label: {
                Text(revealed ? tr("Скрыть ответ", "Hide answer") : tr("Показать ответ", "Show answer"))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(BrandPalette.accent)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(BrandPalette.accent.opacity(0.14), in: Capsule())
            }
            .buttonStyle(.plain)

            if revealed {
                markdownText(answer)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineSpacing(3)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: 18, tint: BrandPalette.accent)
    }
}

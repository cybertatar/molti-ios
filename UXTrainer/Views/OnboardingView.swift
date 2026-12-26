import SwiftUI
import UXTrainerCore

/// Reusable 2×4 grid of 8 professions (used in Onboarding and Profile switcher).
struct ProfessionGridView: View {
    let items: [ProfessionCatalogItem]
    let selected: ProfessionId
    let lang: String
    let compact: Bool
    let onSelect: (ProfessionId) -> Void

    @State private var soonNotice: String? = nil

    init(
        items: [ProfessionCatalogItem] = ProfessionCatalogItem.fallback,
        selected: ProfessionId,
        lang: String,
        compact: Bool = false,
        onSelect: @escaping (ProfessionId) -> Void
    ) {
        self.items = items
        self.selected = selected
        self.lang = lang
        self.compact = compact
        self.onSelect = onSelect
    }

    private func tr(_ ru: String, _ en: String) -> String {
        lang == "en" ? en : ru
    }

    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10),
    ]

    var body: some View {
        VStack(spacing: 10) {
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(items) { item in
                    let active = item.available && selected.rawValue == item.id
                    Button {
                        Haptics.tap()
                        if item.available, let prof = ProfessionId(rawValue: item.id) {
                            onSelect(prof)
                        } else {
                            let name = item.title(lang: lang)
                            withAnimation(.snappy(duration: 0.2)) {
                                soonNotice = tr(
                                    "«\(name)» скоро откроем! Сейчас доступны UX/UI и QA.",
                                    "\"\(name)\" is coming soon! UX/UI and QA are open now."
                                )
                            }
                            Task {
                                try? await Task.sleep(for: .seconds(2.4))
                                await MainActor.run {
                                    withAnimation(.easeOut(duration: 0.2)) {
                                        soonNotice = nil
                                    }
                                }
                            }
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Text(item.emoji)
                                    .font(compact ? .body : .title3)
                                Spacer()
                                if item.available {
                                    if active {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.subheadline)
                                            .foregroundStyle(BrandPalette.accent)
                                    }
                                } else {
                                    Text(tr("Скоро", "Soon"))
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(.secondary)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.primary.opacity(0.08), in: Capsule())
                                }
                            }
                            Text(item.title(lang: lang))
                                .font(.footnote.weight(.bold))
                                .foregroundStyle(item.available ? .primary : .secondary)
                                .lineLimit(1)
                            Text(item.subtitle(lang: lang))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        .padding(compact ? 10 : 12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .surfaceCard(cornerRadius: compact ? 14 : 16)
                        .overlay(
                            RoundedRectangle(cornerRadius: compact ? 14 : 16, style: .continuous)
                                .strokeBorder(
                                    active ? BrandPalette.accent : Color.primary.opacity(item.available ? 0.08 : 0.06),
                                    style: item.available
                                        ? StrokeStyle(lineWidth: active ? 2 : 0.75)
                                        : StrokeStyle(lineWidth: 1, dash: [4, 3])
                                )
                        )
                        .opacity(item.available ? 1 : 0.68)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(active ? .isSelected : [])
                }
            }

            if let soonNotice {
                Text(soonNotice)
                    .font(.caption.weight(.medium))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity)
                    .background(BrandPalette.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }
}

/// 4-step Molti onboarding matching the polished web flow:
/// 1) Profession choice (2×4 grid + top-right "Войти" button)
/// 2) Pace / experience level with live Molti bubble and route-preview cards
/// 3) Beginner 10-second everyday scenario OR Pro 3-question mini warm-up
/// 4) Save progress (Google notice, live Telegram 6-digit link, disabled Apple + modal, Guest)
struct OnboardingView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.colorScheme) private var colorScheme

    private enum Level {
        case beginner
        case pro
    }

    @State private var step: Int = 0
    @State private var selectedProfession: ProfessionId = .ux
    @State private var level: Level = .beginner

    // Beginner 10-sec scenario
    @State private var microOption: Int? = nil

    // Pro 3-question trial
    @State private var trialIndex: Int = 0
    @State private var trialPicked: Int? = nil
    @State private var trialCorrect: Int = 0
    @State private var trialDone: Bool = false

    // Auth step
    @State private var linkCode: String = ""
    @State private var showTelegramField: Bool = false
    @State private var showAppleModal: Bool = false
    @State private var authNotice: String? = nil
    @FocusState private var isCodeFocused: Bool

    private let totalSteps = 4

    private var catalogItems: [ProfessionCatalogItem] {
        appState.content?.fullBundle.professions ?? ProfessionCatalogItem.fallback
    }

    private var trialQuestionIds: [String] {
        selectedProfession == .qa ? ["qaf-029", "qat-024", "qab-040"] : ["h-003", "h-004", "l-001"]
    }

    private var trialQuestions: [Question] {
        guard let all = appState.content?.fullBundle.questions else { return [] }
        let byId = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
        return trialQuestionIds.compactMap { byId[$0] }.filter { ($0.options?.count ?? 0) >= 2 }
    }

    var body: some View {
        ZStack {
            AmbientBackdrop()

            RadialGradient(
                colors: [
                    BrandPalette.accent.opacity(colorScheme == .dark ? 0.16 : 0.09),
                    .clear,
                ],
                center: .top,
                startRadius: 16,
                endRadius: 340
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                topBar

                Group {
                    switch step {
                    case 0:
                        professionStage
                    case 1:
                        levelStage
                    case 2:
                        if level == .beginner {
                            beginnerScenarioStage
                        } else {
                            proTrialStage
                        }
                    default:
                        authStage
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .sheet(isPresented: $showAppleModal) {
            appleComingSoonSheet
                .presentationDetents([.medium])
        }
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack {
            HStack {
                if step > 0 {
                    Button {
                        Haptics.select()
                        isCodeFocused = false
                        withAnimation(.snappy(duration: 0.25)) {
                            if step == 2 {
                                microOption = nil
                                trialPicked = nil
                                trialIndex = 0
                                trialDone = false
                            }
                            step -= 1
                        }
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .frame(width: 40, height: 40)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(appState.tr("Назад", "Back"))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 6) {
                ForEach(0..<totalSteps, id: \.self) { idx in
                    Capsule()
                        .fill(idx <= step ? BrandPalette.accent : Color.primary.opacity(0.16))
                        .frame(width: idx == step ? 24 : 8, height: 5)
                        .animation(.snappy(duration: 0.25), value: step)
                }
            }

            HStack {
                if step == 0 {
                    Button {
                        Haptics.tap()
                        withAnimation(.snappy(duration: 0.25)) { step = 3 }
                    } label: {
                        Text(appState.tr("Войти", "Sign in"))
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(BrandPalette.accent)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(BrandPalette.accent.opacity(0.12), in: Capsule())
                    }
                    .buttonStyle(.plain)
                } else if step == 2 {
                    Button {
                        Haptics.tap()
                        withAnimation(.snappy(duration: 0.25)) { step = 3 }
                    } label: {
                        Text(appState.tr("Пропустить", "Skip"))
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.horizontal, 14)
        .padding(.top, 6)
        .frame(minHeight: 44)
    }

    // MARK: - Step 1: Profession

    private var professionStage: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 16) {
                    MoltiView(mood: .happy, size: 92, interactive: true)
                        .padding(.top, 8)

                    VStack(spacing: 6) {
                        Text(appState.tr("Привет! Я Мольти.\nЧто будем качать?", "Hi! I'm Molti.\nWhat will you master?"))
                            .font(.title2.weight(.bold))
                            .multilineTextAlignment(.center)
                        Text(appState.tr(
                            "Подстроим уроки, тесты и радар навыков. Сменить направление можно в профиле.",
                            "We tailor lessons, quizzes, and your skill radar. Switch anytime in your profile."
                        ))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    }

                    ProfessionGridView(
                        items: catalogItems,
                        selected: selectedProfession,
                        lang: appState.lang,
                        onSelect: { selectedProfession = $0 }
                    )
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 16)
            }
            .scrollIndicators(.hidden)

            Button {
                Haptics.tap()
                withAnimation(.snappy(duration: 0.25)) { step = 1 }
            } label: {
                Text(appState.tr("Дальше", "Continue"))
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .adaptiveGlassButton(prominent: true)
            .tint(BrandPalette.accent)
            .padding(.horizontal, 18)
            .padding(.bottom, 16)
            .padding(.top, 8)
        }
    }

    // MARK: - Step 2: Experience Level

    private var levelStage: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 14) {
                    MoltiView(mood: level == .pro ? .fire : .idle, size: 92, interactive: true)
                        .padding(.top, 6)

                    Text(level == .beginner
                         ? appState.tr(
                             "Без стресса! Покажу одну жизненную задачку без сложных слов.",
                             "No stress! I'll show one everyday puzzle with zero jargon."
                         )
                         : appState.tr(
                             "Класс! Проверим глаз на 3 коротких рабочих кейсах.",
                             "Nice! Let's test your eye on 3 short real-world cases."
                         ))
                    .font(.footnote.weight(.medium))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(BrandPalette.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(BrandPalette.accent.opacity(0.24), lineWidth: 1)
                    )

                    VStack(spacing: 4) {
                        Text(appState.tr("С чего удобнее начать?", "Where should we start?"))
                            .font(.title2.weight(.bold))
                        Text(appState.tr(
                            "Выбери темп: подстроим старт и маршрут под твой опыт.",
                            "Pick your pace: we tailor the intro and route to your experience."
                        ))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    }
                    .padding(.top, 2)

                    levelCard(
                        target: .beginner,
                        emoji: "🌱",
                        title: appState.tr("Начинаю с нуля", "Starting from scratch"),
                        tag: appState.tr("Для старта", "For starters"),
                        desc: appState.tr(
                            "Разберём базу без сложных терминов: от первых схем до уверенной практики.",
                            "Learn the fundamentals without jargon: from first diagrams to confident practice."
                        ),
                        chips: appState.isEn
                            ? ["🖼 Visual diagrams", "💡 Real-life examples", "🌱 Gentle start"]
                            : ["🖼 Наглядные схемы", "💡 Примеры из жизни", "🌱 Мягкий старт"]
                    )

                    levelCard(
                        target: .pro,
                        emoji: "🔥",
                        title: appState.tr("Уже в теме", "Already in the field"),
                        tag: appState.tr("Для практики", "For practice"),
                        desc: appState.tr(
                            "Подсветим слепые зоны на радаре и потренируемся на рабочих кейсах.",
                            "Spot blind spots on your radar and sharpen up on real workplace cases."
                        ),
                        chips: appState.isEn
                            ? ["⚡ 3 real cases", "🕸️ Skill radar", "🎯 Gap focus"]
                            : ["⚡ 3 рабочих кейса", "🕸️ Радар навыков", "🎯 Фокус на пробелах"]
                    )
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 16)
            }
            .scrollIndicators(.hidden)

            Button {
                Haptics.tap()
                microOption = nil
                trialIndex = 0
                trialPicked = nil
                trialCorrect = 0
                trialDone = false
                withAnimation(.snappy(duration: 0.25)) { step = 2 }
            } label: {
                Text(level == .beginner
                     ? appState.tr("Попробовать за 10 секунд", "Try a 10-sec puzzle")
                     : appState.tr("Попробовать 3 вопроса", "Try 3 quick questions"))
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .adaptiveGlassButton(prominent: true)
            .tint(BrandPalette.accent)
            .padding(.horizontal, 18)
            .padding(.bottom, 16)
            .padding(.top, 8)
        }
    }

    private func levelCard(
        target: Level,
        emoji: String,
        title: String,
        tag: String,
        desc: String,
        chips: [String]
    ) -> some View {
        let active = level == target
        return Button {
            Haptics.select()
            withAnimation(.snappy(duration: 0.2)) { level = target }
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    Text(emoji)
                        .font(.title3)
                        .frame(width: 36, height: 36)
                        .background(BrandPalette.accent.opacity(active ? 0.18 : 0.10), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    Text(title)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.primary)
                    Spacer()
                    Text(tag)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(active ? BrandPalette.accent : .secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background((active ? BrandPalette.accent : Color.primary).opacity(active ? 0.14 : 0.07), in: Capsule())
                    if active {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(BrandPalette.accent)
                    }
                }
                Text(desc)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(chips, id: \.self) { chip in
                            Text(chip)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.primary)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(Color.primary.opacity(0.06), in: Capsule())
                        }
                    }
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .surfaceCard(cornerRadius: 18)
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(active ? BrandPalette.accent : .clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Step 3A: Beginner 10-Second Everyday Scenario

    private var beginnerScenarioStage: some View {
        let isQA = selectedProfession == .qa
        let title = isQA
            ? appState.tr("Как лучше ответить коллеге?", "How would you reply first?")
            : appState.tr("Что сделает обычный человек?", "What does a regular person do?")
        let options = isQA
            ? [
                appState.tr("На каком экране и после какого клика это случилось?", "Which screen was it, and what did you tap before it broke?"),
                appState.tr("Попробуй перезагрузить роутер и зайти позже", "Try rebooting your router and check again later"),
            ]
            : [
                appState.tr("Подумает, что зависло, и нажмёт ещё раз", "Thinks it froze and taps again"),
                appState.tr("Спокойно подождёт пару минут без кликов", "Calmly waits a couple minutes without tapping"),
            ]
        let answered = microOption != nil
        let isRight = microOption == 0

        return VStack(spacing: 0) {
            VStack(spacing: 14) {
                MoltiView(mood: answered ? .celebrate : .happy, size: 84, interactive: true)
                    .padding(.top, 8)

                Text(title)
                    .font(.title2.weight(.bold))
                    .multilineTextAlignment(.center)

                // Full-width everyday stage card
                VStack(spacing: 0) {
                    HStack {
                        Text(isQA ? appState.tr("Рабочий чат", "Team chat") : appState.tr("Заказ · 490 ₽", "Order · $19"))
                        Spacer()
                        Text(isQA ? "14:02" : appState.tr("Оплата", "Checkout"))
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(Color.primary.opacity(0.05))

                    if isQA {
                        HStack(alignment: .bottom, spacing: 10) {
                            Text(appState.tr("А", "A"))
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(BrandPalette.accent)
                                .frame(width: 36, height: 36)
                                .background(BrandPalette.accent.opacity(0.18), in: Circle())

                            VStack(alignment: .leading, spacing: 3) {
                                Text(appState.tr("Артём", "Alex"))
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(BrandPalette.accent)
                                Text(appState.tr("Слушай, у меня сайт вообще не работает!!", "Hey, the site is completely broken for me!!"))
                                    .font(.subheadline)
                                    .foregroundStyle(.primary)
                            }
                            .padding(.horizontal, 13)
                            .padding(.vertical, 10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                        }
                        .padding(14)
                    } else {
                        VStack(spacing: 10) {
                            Text(appState.tr("Оплатить", "Pay now"))
                                .font(.headline.weight(.bold))
                                .foregroundStyle(.primary.opacity(0.68))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Color.primary.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            Text(appState.tr("Нажато 5 сек назад · экран замер", "Tapped 5 sec ago · screen froze"))
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Color.primary.opacity(0.06), in: Capsule())
                        }
                        .padding(18)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .surfaceCard(cornerRadius: 18)
            }
            .padding(.horizontal, 18)

            Spacer(minLength: 16)

            // Bottom thumb-zone dock
            VStack(spacing: 10) {
                ForEach(Array(options.enumerated()), id: \.offset) { idx, opt in
                    let picked = microOption == idx
                    let right = idx == 0
                    let badge = answered ? (right ? "✓" : (picked ? "✕" : (idx == 0 ? "A" : "B"))) : (idx == 0 ? "A" : "B")
                    let border: Color = answered ? (right ? BrandPalette.success : (picked ? BrandPalette.coral : .clear)) : .clear

                    Button {
                        microOption = idx
                        if right { Haptics.success() } else { Haptics.tap() }
                    } label: {
                        HStack(spacing: 12) {
                            Text(badge)
                                .font(.footnote.weight(.bold))
                                .foregroundStyle(answered && (right || picked) ? .white : .secondary)
                                .frame(width: 28, height: 28)
                                .background(
                                    answered && right ? BrandPalette.success
                                    : (answered && picked ? BrandPalette.coral : Color.primary.opacity(0.08)),
                                    in: Circle()
                                )
                            Text(opt)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.primary)
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                        }
                        .padding(14)
                        .surfaceCard(cornerRadius: 16)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(border, lineWidth: 1.8)
                        )
                        .opacity(answered && !right && !picked ? 0.45 : 1)
                    }
                    .buttonStyle(.plain)
                    .disabled(answered)
                }

                if answered {
                    HStack(alignment: .top, spacing: 10) {
                        Text(isRight ? "✨" : "💡")
                        VStack(alignment: .leading, spacing: 2) {
                            Text(isRight
                                 ? (isQA ? appState.tr("Ты уже думаешь как QA-инженер!", "You already think like a QA engineer!")
                                         : appState.tr("Ты уже думаешь как UX-дизайнер!", "You already think like a UX designer!"))
                                 : (isQA ? appState.tr("Иногда спасает, но баг так не найти!", "Sometimes it helps, but it won't find the bug!")
                                         : appState.tr("В жизни мало кто ждёт в тишине!", "Few people wait in silence!")))
                            .font(.subheadline.weight(.bold))
                            Text(isRight
                                 ? (isQA ? appState.tr("Тестирование начинается не со сложных программ, а с умения спокойно уточнить факты.", "Testing starts not with complex tools, but with calmly gathering the facts.")
                                         : appState.tr("Хороший интерфейс всегда подаёт сигнал, что всё идёт по плану.", "A good interface always signals that things are working."))
                                 : (isQA ? appState.tr("QA всегда начинает с простого: где нажали и что произошло.", "QA always starts simple: what was tapped and what happened.")
                                         : appState.tr("Обычно люди жмут повторно и рискуют оплатить дважды. Хороший UX убирает эту тревогу.", "Most people tap again and risk paying twice. Good UX removes that anxiety.")))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        }
                    }
                    .padding(13)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background((isRight ? BrandPalette.success : BrandPalette.accent).opacity(0.12), in: RoundedRectangle(cornerRadius: 15, style: .continuous))

                    Button {
                        Haptics.tap()
                        withAnimation(.snappy(duration: 0.25)) { step = 3 }
                    } label: {
                        Text(appState.tr("Сохранить прогресс", "Save my progress"))
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                    }
                    .adaptiveGlassButton(prominent: true)
                    .tint(BrandPalette.accent)
                } else {
                    Text(appState.tr("Выбери один из вариантов", "Pick one of the options"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 4)
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 16)
        }
    }

    // MARK: - Step 3B: Pro 3-Question Warm-up

    private var proTrialStage: some View {
        let qs = trialQuestions
        guard !trialDone, trialIndex < qs.count else {
            return AnyView(
                VStack(spacing: 18) {
                    Spacer()
                    MoltiView(mood: .celebrate, size: 112, interactive: true)
                    Text(appState.tr("Отлично! \(trialCorrect) из \(max(1, qs.count))", "Awesome! \(trialCorrect) of \(max(1, qs.count))"))
                        .font(.title2.weight(.bold))
                    Text(appState.tr(
                        "Вот так просто всё и работает: короткие разборы, визуальные схемы и практика по 5 минут в день.",
                        "That is the whole rhythm: crisp explanations, visual diagrams, and 5 minutes of practice a day."
                    ))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                    Spacer()
                    Button {
                        Haptics.tap()
                        withAnimation(.snappy(duration: 0.25)) { step = 3 }
                    } label: {
                        Text(appState.tr("Сохранить прогресс", "Save my progress"))
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                    }
                    .adaptiveGlassButton(prominent: true)
                    .tint(BrandPalette.accent)
                    .padding(.horizontal, 18)
                    .padding(.bottom, 16)
                }
            )
        }

        let q = qs[trialIndex]
        let opts = q.options ?? []
        let answered = trialPicked != nil
        let right = trialPicked == q.correctIndex

        return AnyView(
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(appState.tr("Проба \(trialIndex + 1) из \(qs.count)", "Warm-up \(trialIndex + 1) of \(qs.count)"))
                                .font(.caption.weight(.bold))
                                .foregroundStyle(BrandPalette.accent)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(BrandPalette.accent.opacity(0.12), in: Capsule())
                            Spacer()
                            MoltiView(mood: answered ? (right ? .happy : .oops) : .idle, size: 54)
                        }

                        if let imgKey = q.image, let ill = appState.content?.illustrations[imgKey] {
                            IllustrationView(illustration: ill)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }

                        Text(q.text)
                            .font(.headline)

                        ForEach(Array(opts.enumerated()), id: \.offset) { idx, opt in
                            let isCorrectOpt = idx == q.correctIndex
                            let isPicked = trialPicked == idx
                            Button {
                                trialPicked = idx
                                if isCorrectOpt {
                                    trialCorrect += 1
                                    Haptics.success()
                                } else {
                                    Haptics.error()
                                }
                            } label: {
                                Text(opt)
                                    .font(.subheadline)
                                    .foregroundStyle(.primary)
                                    .multilineTextAlignment(.leading)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(13)
                                    .surfaceCard(cornerRadius: 14)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .strokeBorder(
                                                answered
                                                    ? (isCorrectOpt ? BrandPalette.success : (isPicked ? BrandPalette.coral : .clear))
                                                    : .clear,
                                                lineWidth: 1.8
                                            )
                                    )
                            }
                            .buttonStyle(.plain)
                            .disabled(answered)
                        }

                        if answered {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(right ? appState.tr("Верно!", "Nice!") : appState.tr("Хорошая попытка!", "Good try!"))
                                    .font(.subheadline.weight(.bold))
                                Text(q.summary)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background((right ? BrandPalette.success : BrandPalette.coral).opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 16)
                }
                .scrollIndicators(.hidden)

                if answered {
                    Button {
                        Haptics.tap()
                        if trialIndex + 1 < qs.count {
                            trialIndex += 1
                            trialPicked = nil
                        } else {
                            trialDone = true
                            Haptics.milestone()
                        }
                    } label: {
                        Text(trialIndex + 1 < qs.count
                             ? appState.tr("Следующий вопрос", "Next question")
                             : appState.tr("Посмотреть итог", "See result"))
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                    }
                    .adaptiveGlassButton(prominent: true)
                    .tint(BrandPalette.accent)
                    .padding(.horizontal, 18)
                    .padding(.bottom, 16)
                }
            }
        )
    }

    // MARK: - Step 4: Save Progress / Auth

    private var authStage: some View {
        VStack(spacing: 16) {
            VStack(spacing: 10) {
                MoltiView(mood: .celebrate, size: 92, interactive: true)
                    .padding(.top, 8)
                Text(appState.tr("Сохрани свой прогресс", "Save your progress"))
                    .font(.title2.weight(.bold))
                Text(appState.tr(
                    "Вход занимает 5 секунд. Никакого спама и лишних паролей.",
                    "Sign in takes 5 seconds. No spam, no extra passwords."
                ))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            }

            VStack(alignment: .leading, spacing: 10) {
                perkRow("🔥", appState.tr("Серия дней и заморозки не сгорят", "Keep your streak and freezes safe"))
                perkRow("🕸️", appState.tr("Радар навыков и пройденные уроки", "Skill radar and completed lessons"))
                perkRow("📱", appState.tr("Перенос прогресса из Telegram и обратно", "Sync progress with Telegram anytime"))
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .surfaceCard(cornerRadius: 18)

            if showTelegramField && !appState.isTelegramLinked {
                VStack(spacing: 8) {
                    Link(destination: TelegramSyncService.botLinkURL) {
                        Label(appState.tr("Получить код в боте", "Get code in bot"), systemImage: "paperplane.fill")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(BrandPalette.accent)
                    }
                    HStack(spacing: 8) {
                        TextField(appState.tr("6-значный код", "6-digit code"), text: $linkCode)
                            .keyboardType(.numberPad)
                            .textContentType(.oneTimeCode)
                            .focused($isCodeFocused)
                            .padding(.horizontal, 12)
                            .frame(height: 44)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .onChange(of: linkCode) { _, val in
                                let cleaned = String(val.filter(\.isNumber).prefix(6))
                                if cleaned != val { linkCode = cleaned }
                            }
                        Button {
                            isCodeFocused = false
                            let code = linkCode
                            linkCode = ""
                            Task { await appState.linkWithTelegram(code: code) }
                        } label: {
                            Text(appState.isSyncing ? "..." : appState.tr("Связать", "Link"))
                                .font(.footnote.weight(.bold))
                                .padding(.horizontal, 16)
                                .frame(height: 44)
                                .background(linkCode.count == 6 ? BrandPalette.accent : Color.primary.opacity(0.10), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .foregroundStyle(linkCode.count == 6 ? .white : .secondary)
                        }
                        .buttonStyle(.plain)
                        .disabled(linkCode.count != 6 || appState.isSyncing)
                    }
                    if let err = appState.syncError {
                        Text(err).font(.caption).foregroundStyle(BrandPalette.coral)
                    }
                }
                .padding(12)
                .surfaceCard(cornerRadius: 16)
            }

            if appState.isTelegramLinked {
                Label(appState.tr("Telegram успешно подключён!", "Telegram linked!"), systemImage: "checkmark.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(BrandPalette.success)
            }

            if let authNotice {
                Text(authNotice)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Spacer(minLength: 8)

            VStack(spacing: 10) {
                Button {
                    Haptics.tap()
                    authNotice = appState.tr(
                        "Вход через Google подключится после настройки OAuth Client ID.",
                        "Google Sign-In activates once OAuth Client IDs are configured."
                    )
                } label: {
                    HStack(spacing: 10) {
                        Text("G").font(.headline.weight(.black))
                        Text(appState.tr("Войти через Google", "Continue with Google"))
                            .font(.subheadline.weight(.semibold))
                    }
                    .foregroundStyle(Color(red: 0.12, green: 0.12, blue: 0.12))
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.black.opacity(0.12), lineWidth: 1))
                }
                .buttonStyle(.plain)

                Button {
                    Haptics.tap()
                    withAnimation(.snappy(duration: 0.25)) {
                        showTelegramField.toggle()
                    }
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "paperplane.fill")
                        Text(appState.tr("Войти через Telegram", "Continue with Telegram"))
                            .font(.subheadline.weight(.semibold))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(Color(red: 0.165, green: 0.671, blue: 0.933), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)

                Button {
                    Haptics.tap()
                    showAppleModal = true
                } label: {
                    ZStack {
                        HStack(spacing: 8) {
                            Image(systemName: "apple.logo")
                            Text(appState.tr("Войти через Apple", "Continue with Apple"))
                                .font(.subheadline.weight(.semibold))
                        }
                        .foregroundStyle(.secondary)

                        HStack {
                            Spacer()
                            Text(appState.tr("Скоро", "Soon"))
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.primary.opacity(0.08), in: Capsule())
                        }
                        .padding(.trailing, 14)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.16), style: StrokeStyle(lineWidth: 1.3, dash: [5, 4]))
                    )
                }
                .buttonStyle(.plain)

                HStack(spacing: 10) {
                    Rectangle().fill(Color.primary.opacity(0.12)).frame(height: 1)
                    Text(appState.tr("или", "or"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Rectangle().fill(Color.primary.opacity(0.12)).frame(height: 1)
                }

                Button {
                    isCodeFocused = false
                    Task {
                        await appState.completeOnboarding(
                            displayName: "",
                            avatar: appState.progress.keglAvatar,
                            dailyGoal: 5,
                            profession: selectedProfession
                        )
                    }
                } label: {
                    Text(appState.isTelegramLinked
                         ? appState.tr("Перейти к тренировкам", "Start practicing")
                         : appState.tr("Продолжить как Гость", "Continue as Guest"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(Color.clear, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.18), lineWidth: 1.3)
                        )
                }
                .buttonStyle(.plain)

                Text(appState.tr(
                    "В гостевом режиме прогресс хранится только на этом устройстве. Войти можно позже в профиле.",
                    "Guest progress is saved on this device only. You can sign in later in your profile."
                ))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            }
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 16)
    }

    private func perkRow(_ emoji: String, _ text: String) -> some View {
        HStack(spacing: 10) {
            Text(emoji)
                .frame(width: 28, height: 28)
                .background(BrandPalette.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            Text(text)
                .font(.subheadline)
        }
    }

    private var appleComingSoonSheet: some View {
        VStack(spacing: 14) {
            MoltiView(mood: .oops, size: 78)
            Text(appState.tr("Sign in with Apple появится позже", "Sign in with Apple is coming soon"))
                .font(.headline.weight(.bold))
                .multilineTextAlignment(.center)
            Text(appState.tr(
                "Этот способ входа включится сразу после выхода приложения в App Store. Сейчас можно войти через Google, связать Telegram или продолжить как Гость.",
                "This option unlocks once the app launches on the App Store. Right now you can use Google, link Telegram, or continue as Guest."
            ))
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            Button {
                showAppleModal = false
            } label: {
                Text(appState.tr("Понятно", "Got it"))
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .adaptiveGlassButton(prominent: true)
            .tint(BrandPalette.accent)
        }
        .padding(24)
    }
}

/// Serious 50-question Theory Exam intro sheet.
struct ExamIntroSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let profLabel = appState.progress.profession == .qa ? "QA" : "UX"
        let trackCount = appState.content?.bundle.tracks.count ?? 25
        NavigationStack {
            ZStack {
                AmbientBackdrop()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(spacing: 10) {
                            ZStack {
                                Circle()
                                    .fill(BrandPalette.indigo.opacity(0.16))
                                    .frame(width: 68, height: 68)
                                Image(systemName: "hexagon.fill")
                                    .font(.system(size: 30, weight: .semibold))
                                    .foregroundStyle(BrandPalette.indigo)
                            }

                            Text(appState.tr("Экзамен по теории \(profLabel)", "\(profLabel) Theory Exam"))
                                .font(.title2.weight(.bold))
                                .multilineTextAlignment(.center)

                            Text(appState.tr(
                                "Серьёзная проверка теоретической базы по всем \(trackCount) темам тренажёра.",
                                "A thorough check of your theory across all \(trackCount) topics."
                            ))
                            .font(AppFont.body)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)

                        HStack(spacing: 10) {
                            examStatTile(
                                value: "\(DiagnosticEngine.examQuestionCount)",
                                label: appState.tr("вопросов", "questions")
                            )
                            examStatTile(
                                value: "\(trackCount)",
                                label: appState.tr("тем", "topics")
                            )
                            examStatTile(
                                value: "~15",
                                label: appState.tr("минут", "minutes")
                            )
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            Label(
                                appState.tr("Важно про оценку уровня", "About the level estimate"),
                                systemImage: "info.circle.fill"
                            )
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(BrandPalette.accent)

                            Text(appState.tr(
                                "Экзамен измеряет только теоретическую базу. Он показывает сильные стороны и зоны роста на 6-осевом радаре, но не заменяет реальный опыт работы.",
                                "This exam measures theoretical knowledge. It highlights strengths and growth areas on the 6-axis radar and does not replace real-world job experience."
                            ))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .surfaceCard(cornerRadius: 20)
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 24)
                }
                .scrollIndicators(.hidden)
                .safeAreaInset(edge: .bottom) {
                    Button {
                        dismiss()
                        appState.startDiagnostic()
                    } label: {
                        Label(
                            appState.tr("Начать экзамен (50 вопросов)", "Start Exam (50 questions)"),
                            systemImage: "play.fill"
                        )
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                    }
                    .adaptiveGlassButton(prominent: true)
                    .tint(BrandPalette.indigo)
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 10)
                }
            }
            .navigationTitle(appState.tr("Экзамен", "Exam"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").font(.subheadline.weight(.semibold))
                    }
                    .accessibilityLabel(appState.tr("Закрыть", "Close"))
                }
            }
        }
    }

    private func examStatTile(value: String, label: String) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.title3.weight(.bold).monospacedDigit())
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .surfaceCard(cornerRadius: 16)
    }
}

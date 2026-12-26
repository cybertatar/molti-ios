import SwiftUI
import UXTrainerCore

struct QuizView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    let session: QuizSession

    @State private var currentIndex: Int = 0
    @State private var results: [Bool] = []
    @State private var isSubmitted: Bool = false
    @State private var lastCorrect: Bool = false
    @State private var isFinished: Bool = false

    // Mechanic states
    @State private var shuffledOptionIndices: [Int] = []
    @State private var selectedChoice: Int? = nil
    @State private var selectedMulti: Set<Int> = []
    @State private var orderItems: [String] = []
    @State private var matchRightOptions: [String] = []
    @State private var matchAssignments: [String: String] = [:]
    @State private var activeMatchLeft: String? = nil
    @State private var sliderValue: Double = 0
    @State private var selectedZones: Set<String> = []
    @State private var shareImage: UIImage? = nil
    @State private var showShareSheet: Bool = false

    private var question: Question {
        session.questions[min(currentIndex, max(0, session.questions.count - 1))]
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientBackdrop()

                if isFinished {
                    summaryView
                } else {
                    questionBody
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .onAppear {
                prepareState(for: question)
            }
        }
    }

    private var quizTopBar: some View {
        let progress = Double(currentIndex + (isSubmitted ? 1 : 0)) / Double(max(1, session.questions.count))
        return HStack(spacing: 14) {
            Button {
                Haptics.tap()
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 34, height: 34)
                    .background(Color.primary.opacity(0.06), in: Circle())
                    .frame(width: 44, height: 44)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(appState.tr("Закрыть", "Close"))

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.primary.opacity(0.10))
                    Capsule()
                        .fill(BrandPalette.accent)
                        .frame(width: max(8, geo.size.width * progress))
                        .animation(.snappy(duration: 0.25), value: progress)
                }
            }
            .frame(height: 6)

            Text("\(currentIndex + 1)/\(session.questions.count)")
                .font(.footnote.weight(.semibold).monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(minWidth: 30, alignment: .trailing)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private var questionBody: some View {
        ScrollViewReader { proxy in
            VStack(spacing: 0) {
                quizTopBar

                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        // Light single-line metadata (no interpuncts)
                        if let track = appState.content?.trackById[question.track] {
                            HStack(spacing: 8) {
                                Text(track.title)
                                    .font(.footnote.weight(.medium))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                Spacer(minLength: 4)
                                Text(question.kind.localizedLabel(lang: appState.lang))
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Color.primary.opacity(0.06), in: Capsule())
                            }
                        }

                        Text(question.text)
                            .font(.title3.weight(.bold))
                            .fixedSize(horizontal: false, vertical: true)

                        // Optional scenario image (non-interactive for non-hotspot/spot)
                        if question.kind != .hotspot && question.kind != .spot,
                           let imgKey = question.image,
                           let ill = appState.content?.illustrations[imgKey] {
                            IllustrationView(illustration: ill)
                                .padding(10)
                                .surfaceCard(cornerRadius: 18)
                        }

                        // Mechanic view
                        mechanicView

                        if isSubmitted {
                            explanationCard
                                .id("explanationCard")
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                    .padding(.bottom, 24)
                }
                .scrollIndicators(.hidden)
            }
            .safeAreaInset(edge: .bottom) {
                bottomActionBar
            }
            .onChange(of: isSubmitted) { _, submitted in
                if submitted {
                    withAnimation(.easeOut(duration: 0.25)) {
                        proxy.scrollTo("explanationCard", anchor: .bottom)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var bottomActionBar: some View {
        if isSubmitted {
            VStack(spacing: 0) {
                Button {
                    advance()
                } label: {
                    Text(currentIndex + 1 < session.questions.count
                         ? appState.tr("Дальше", "Next")
                         : appState.tr("Показать итоги", "See results"))
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .adaptiveGlassButton(prominent: true)
                .tint(BrandPalette.accent)
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .background(.ultraThinMaterial)
        } else if needsExplicitSubmitButton {
            VStack(spacing: 0) {
                Button {
                    submitCurrent()
                } label: {
                    Text(appState.tr("Проверить ответ", "Check answer"))
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .adaptiveGlassButton(prominent: true)
                .tint(BrandPalette.accent)
                .disabled(!canSubmitCurrent)
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .background(.ultraThinMaterial)
        }
    }

    private var needsExplicitSubmitButton: Bool {
        switch question.kind {
        case .choice, .imageChoice, .hotspot:
            return false
        case .multi, .order, .match, .slider, .spot:
            return true
        }
    }

    private var canSubmitCurrent: Bool {
        switch question.kind {
        case .multi: return !selectedMulti.isEmpty
        case .order: return !orderItems.isEmpty
        case .match: return matchAssignments.count == (question.pairs?.count ?? 0)
        case .slider: return true
        case .spot: return !selectedZones.isEmpty
        default: return true
        }
    }

    @ViewBuilder
    private var mechanicView: some View {
        switch question.kind {
        case .choice:
            choiceMechanic
        case .imageChoice:
            imageChoiceMechanic
        case .multi:
            multiMechanic
        case .order:
            orderMechanic
        case .match:
            matchMechanic
        case .slider:
            sliderMechanic
        case .hotspot:
            hotspotMechanic
        case .spot:
            spotMechanic
        }
    }

    // MARK: - 1. Choice
    private var choiceMechanic: some View {
        let options = question.options ?? []
        let order = shuffledOptionIndices.count == options.count ? shuffledOptionIndices : Array(options.indices)
        return VStack(spacing: 10) {
            ForEach(order, id: \.self) { idx in
                let text = options[idx]
                let isSelected = selectedChoice == idx
                let isCorrect = question.correctIndex == idx
                let tint: Color? = {
                    if !isSubmitted { return isSelected ? BrandPalette.accent : nil }
                    if isCorrect { return BrandPalette.success }
                    if isSelected { return BrandPalette.coral }
                    return nil
                }()

                Button {
                    guard !isSubmitted else { return }
                    selectedChoice = idx
                    submitCurrent()
                } label: {
                    HStack(spacing: 12) {
                        Text(text)
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.leading)
                        Spacer()
                        if isSubmitted && isCorrect {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(BrandPalette.success)
                        } else if isSubmitted && isSelected && !isCorrect {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(BrandPalette.coral)
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                    .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .glassCard(cornerRadius: 16, tint: tint, interactive: !isSubmitted)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - 2. Image Choice
    private var imageChoiceMechanic: some View {
        let options = question.options ?? []
        let order = shuffledOptionIndices.count == options.count ? shuffledOptionIndices : Array(options.indices)
        let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
        return LazyVGrid(columns: columns, spacing: 10) {
            ForEach(Array(order.enumerated()), id: \.element) { displayIdx, idx in
                let key = options[idx]
                let isSelected = selectedChoice == idx
                let isCorrect = question.correctIndex == idx
                let tint: Color? = {
                    if !isSubmitted { return isSelected ? BrandPalette.indigo : nil }
                    if isCorrect { return BrandPalette.mint }
                    if isSelected { return BrandPalette.coral }
                    return nil
                }()

                Button {
                    guard !isSubmitted else { return }
                    selectedChoice = idx
                    submitCurrent()
                } label: {
                    VStack(spacing: 8) {
                        if let ill = appState.content?.illustrations[key] {
                            IllustrationView(illustration: ill)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        } else {
                            Text(key).font(.caption)
                        }
                        Text(displayIdx == 0 ? appState.tr("Вариант A", "Option A") : displayIdx == 1 ? appState.tr("Вариант B", "Option B") : appState.tr("Вариант \(displayIdx + 1)", "Option \(displayIdx + 1)"))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(isSubmitted && isCorrect ? BrandPalette.mint : .secondary)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity)
                    .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .glassCard(cornerRadius: 20, tint: tint, interactive: !isSubmitted)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - 3. Multi Select
    private var multiMechanic: some View {
        let options = question.options ?? []
        let order = shuffledOptionIndices.count == options.count ? shuffledOptionIndices : Array(options.indices)
        let correctSet = Set(question.correctIndices ?? [])
        let isImageGrid = question.images == true

        return Group {
            if isImageGrid {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(order, id: \.self) { idx in
                        let key = options[idx]
                        let isSel = selectedMulti.contains(idx)
                        let tint: Color? = {
                            if !isSubmitted { return isSel ? BrandPalette.indigo : nil }
                            if correctSet.contains(idx) { return BrandPalette.mint }
                            if isSel { return BrandPalette.coral }
                            return nil
                        }()
                        Button {
                            guard !isSubmitted else { return }
                            Haptics.select()
                            if isSel { selectedMulti.remove(idx) } else { selectedMulti.insert(idx) }
                        } label: {
                            VStack(spacing: 6) {
                                if let ill = appState.content?.illustrations[key] {
                                    IllustrationView(illustration: ill)
                                }
                                Image(systemName: isSel ? "checkmark.square.fill" : "square")
                                    .foregroundStyle(isSel ? BrandPalette.indigo : .secondary)
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity)
                            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .glassCard(cornerRadius: 16, tint: tint, interactive: !isSubmitted)
                        }
                        .buttonStyle(.plain)
                    }
                }
            } else {
                VStack(spacing: 10) {
                    ForEach(order, id: \.self) { idx in
                        let text = options[idx]
                        let isSel = selectedMulti.contains(idx)
                        let tint: Color? = {
                            if !isSubmitted { return isSel ? BrandPalette.indigo : nil }
                            if correctSet.contains(idx) { return BrandPalette.mint }
                            if isSel { return BrandPalette.coral }
                            return nil
                        }()
                        Button {
                            guard !isSubmitted else { return }
                            Haptics.select()
                            if isSel { selectedMulti.remove(idx) } else { selectedMulti.insert(idx) }
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: isSel ? "checkmark.square.fill" : "square")
                                    .foregroundStyle(isSel ? BrandPalette.indigo : .secondary)
                                Text(text)
                                    .font(.subheadline)
                                    .foregroundStyle(.primary)
                                    .multilineTextAlignment(.leading)
                                Spacer()
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .glassCard(cornerRadius: 16, tint: tint, interactive: !isSubmitted)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - 4. Order
    private var orderMechanic: some View {
        let expected = question.items ?? []
        return VStack(spacing: 8) {
            ForEach(Array(orderItems.enumerated()), id: \.element) { idx, item in
                let isRightPos = isSubmitted && idx < expected.count && expected[idx] == item
                let tint: Color? = isSubmitted ? (isRightPos ? BrandPalette.mint : BrandPalette.coral) : nil

                HStack(spacing: 12) {
                    Text("\(idx + 1)")
                        .font(.caption.weight(.bold).monospacedDigit())
                        .frame(width: 24, height: 24)
                        .background(BrandPalette.indigo.opacity(0.18), in: Circle())
                        .foregroundStyle(BrandPalette.indigo)

                    Text(item)
                        .font(.subheadline)
                        .multilineTextAlignment(.leading)

                    Spacer()

                    if !isSubmitted {
                        HStack(spacing: 2) {
                            Button {
                                guard idx > 0 else { return }
                                Haptics.select()
                                withAnimation(.snappy) { orderItems.swapAt(idx, idx - 1) }
                            } label: {
                                Image(systemName: "chevron.up")
                                    .frame(width: 44, height: 44)
                                    .contentShape(Rectangle())
                            }
                            .disabled(idx == 0)
                            .accessibilityLabel(appState.tr("Переместить выше", "Move up"))

                            Button {
                                guard idx + 1 < orderItems.count else { return }
                                Haptics.select()
                                withAnimation(.snappy) { orderItems.swapAt(idx, idx + 1) }
                            } label: {
                                Image(systemName: "chevron.down")
                                    .frame(width: 44, height: 44)
                                    .contentShape(Rectangle())
                            }
                            .disabled(idx + 1 == orderItems.count)
                            .accessibilityLabel(appState.tr("Переместить ниже", "Move down"))
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(.secondary)
                    }
                }
                .padding(12)
                .glassCard(cornerRadius: 16, tint: tint)
            }
        }
    }

    // MARK: - 5. Match Pairs
    private var matchMechanic: some View {
        let pairs = question.pairs ?? []
        let leftItems = pairs.compactMap { $0.first }

        return VStack(alignment: .leading, spacing: 12) {
            Text(appState.tr("Выбери элемент слева, затем его пару справа", "Pick an item on the left, then its match on the right"))
                .font(.caption)
                .foregroundStyle(.secondary)

            VStack(spacing: 8) {
                ForEach(leftItems, id: \.self) { left in
                    let assigned = matchAssignments[left]
                    let isSelected = activeMatchLeft == left
                    let expectedRight = pairs.first(where: { $0.first == left })?.last
                    let tint: Color? = {
                        if isSubmitted { return assigned == expectedRight ? BrandPalette.mint : BrandPalette.coral }
                        if isSelected { return BrandPalette.indigo }
                        if assigned != nil { return BrandPalette.mint }
                        return nil
                    }()

                    Button {
                        guard !isSubmitted else { return }
                        Haptics.select()
                        activeMatchLeft = left
                    } label: {
                        HStack {
                            Text(left)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.primary)
                                .multilineTextAlignment(.leading)
                            Spacer()
                            if let assigned {
                                Text(assigned)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(BrandPalette.mint)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(BrandPalette.mint.opacity(0.14), in: Capsule())
                            } else {
                                Text(appState.tr("Выбрать", "Choose"))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .glassCard(cornerRadius: 14, tint: tint, interactive: !isSubmitted)
                    }
                    .buttonStyle(.plain)
                }
            }

            if !isSubmitted {
                Text(appState.tr("Варианты справа:", "Right-side options:"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                FlowWrapLayout(spacing: 8) {
                    ForEach(matchRightOptions, id: \.self) { right in
                        let used = matchAssignments.values.contains(right)
                        Button {
                            guard let left = activeMatchLeft ?? leftItems.first(where: { matchAssignments[$0] == nil }) else { return }
                            Haptics.select()
                            // Clear previous owner of this right item
                            for (k, v) in matchAssignments where v == right {
                                matchAssignments.removeValue(forKey: k)
                            }
                            matchAssignments[left] = right
                            activeMatchLeft = leftItems.first(where: { matchAssignments[$0] == nil })
                        } label: {
                            Text(right)
                                .font(.caption.weight(.medium))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .contentShape(Capsule())
                                .glassPill(tint: used ? nil : BrandPalette.indigo, interactive: true)
                        }
                        .buttonStyle(.plain)
                        .opacity(used ? 0.45 : 1)
                    }
                }
            }
        }
    }

    // MARK: - 6. Slider
    private var sliderMechanic: some View {
        let minVal = question.min ?? 0
        let maxVal = question.max ?? 100
        let stepVal = max(0.1, question.step ?? 1)
        let unit = question.unit ?? ""

        return VStack(spacing: 14) {
            Text("\(formatNumber(sliderValue))\(unit)")
                .font(.system(size: 36, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(isSubmitted ? (lastCorrect ? BrandPalette.mint : BrandPalette.coral) : BrandPalette.indigo)

            Slider(value: $sliderValue, in: minVal...maxVal, step: stepVal)
                .tint(BrandPalette.mint)
                .disabled(isSubmitted)
                .onChange(of: sliderValue) { _, _ in
                    if !isSubmitted { Haptics.select() }
                }

            HStack {
                Text("\(formatNumber(minVal))\(unit)")
                Spacer()
                Text("\(formatNumber(maxVal))\(unit)")
            }
            .font(.caption.monospacedDigit())
            .foregroundStyle(.secondary)

            if isSubmitted, let target = question.target, let tol = question.tolerance {
                Text("\(appState.tr("Верный диапазон:", "Correct range:")) \(formatNumber(target - tol)) – \(formatNumber(target + tol))\(unit)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(BrandPalette.mint)
            }
        }
        .padding(16)
        .glassCard(cornerRadius: 20)
    }

    // MARK: - 7. Hotspot
    private var hotspotMechanic: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(appState.tr("Нажми прямо на проблемный элемент на макете", "Tap directly on the issue in the layout"))
                .font(.caption)
                .foregroundStyle(.secondary)

            if let imgKey = question.image, let ill = appState.content?.illustrations[imgKey] {
                let correctSet: Set<String> = isSubmitted ? Set([question.zone].compactMap { $0 }) : []
                let wrongSet: Set<String> = isSubmitted ? selectedZones.subtracting(correctSet) : []

                IllustrationView(
                    illustration: ill,
                    interactiveZones: true,
                    selectedZones: selectedZones,
                    correctZones: correctSet,
                    wrongZones: wrongSet
                ) { zone in
                    guard !isSubmitted else { return }
                    selectedZones = [zone]
                    submitCurrent()
                }
                .padding(10)
                .glassCard(cornerRadius: 18)
            }
        }
    }

    // MARK: - 8. Spot All
    private var spotMechanic: some View {
        let targetCount = question.zones?.count ?? 0
        return VStack(alignment: .leading, spacing: 8) {
            Text(appState.tr(
                "Отметь все проблемные зоны (выбрано \(selectedZones.count) из \(targetCount))",
                "Mark all problem areas (\(selectedZones.count) of \(targetCount) selected)"
            ))
                .font(.caption)
                .foregroundStyle(.secondary)

            if let imgKey = question.image, let ill = appState.content?.illustrations[imgKey] {
                let expected = Set(question.zones ?? [])
                let correctSet: Set<String> = isSubmitted ? expected : []
                let wrongSet: Set<String> = isSubmitted ? selectedZones.subtracting(expected) : []

                IllustrationView(
                    illustration: ill,
                    interactiveZones: true,
                    selectedZones: selectedZones,
                    correctZones: correctSet,
                    wrongZones: wrongSet
                ) { zone in
                    guard !isSubmitted else { return }
                    Haptics.select()
                    if selectedZones.contains(zone) {
                        selectedZones.remove(zone)
                    } else {
                        selectedZones.insert(zone)
                    }
                }
                .padding(10)
                .glassCard(cornerRadius: 18)
            }
        }
    }

    // MARK: - Explanation
    private var explanationCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(
                lastCorrect ? appState.tr("Верно!", "Correct!") : appState.tr("Не совсем так", "Not quite"),
                systemImage: lastCorrect ? "checkmark.seal.fill" : "exclamationmark.triangle.fill"
            )
            .font(.headline)
            .foregroundStyle(lastCorrect ? BrandPalette.success : BrandPalette.coral)

            Text(question.summary)
                .font(.subheadline.weight(.semibold))

            markdownText(question.explanation)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineSpacing(3)

            if let fixKey = question.fix, let fixIll = appState.content?.illustrations[fixKey] {
                VStack(alignment: .leading, spacing: 6) {
                    Text(appState.tr("Как правильно", "Better approach"))
                        .font(.caption.weight(.bold))
                        .foregroundStyle(BrandPalette.mint)
                    IllustrationView(illustration: fixIll)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .padding(.top, 4)
            }

            if let primaryLink = question.links.first, let url = URL(string: primaryLink.url) {
                Link(destination: url) {
                    Label(primaryLink.title, systemImage: "book.closed")
                        .font(.caption.weight(.semibold))
                        .frame(minHeight: 36, alignment: .leading)
                }
                .tint(BrandPalette.accent)
                .padding(.top, 2)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: 22, tint: lastCorrect ? BrandPalette.success : BrandPalette.coral)
    }

    // MARK: - Summary
    private var summaryView: some View {
        let correctCount = results.filter { $0 }.count
        let total = max(1, session.questions.count)
        let pct = Int(round(Double(correctCount) / Double(total) * 100))
        let grade = QuizGrade.from(pct: pct)
        let isGood = grade.isHappyKegl
        let isPerfect = pct == 100

        let gradeColor: Color = {
            switch grade {
            case .excellent: BrandPalette.success
            case .good: BrandPalette.accent
            case .fair: BrandPalette.amber
            case .poor: BrandPalette.coral
            }
        }()

        let headline: String = {
            switch grade {
            case .excellent:
                return isPerfect
                    ? appState.tr("Безупречно!", "Flawless!")
                    : appState.tr("Отличный результат!", "Excellent work!")
            case .good:
                return appState.tr("Хорошая тренировка!", "Good practice!")
            case .fair:
                return appState.tr("Удовлетворительно", "Fair result")
            case .poor:
                return appState.tr("Мольти верит в реванш", "Molti wants a rematch")
            }
        }()

        let subtitle: String = {
            switch grade {
            case .excellent:
                return appState.tr(
                    "Мольти светится от радости! Отличное владение темой.",
                    "Molti is glowing with pride! Strong mastery of the topic."
                )
            case .good:
                return appState.tr(
                    "Уверенные ответы. База крепнет с каждым днём.",
                    "Confident answers. Your instincts get sharper every day."
                )
            case .fair:
                return appState.tr(
                    "Основа есть, но часть вопросов лучше закрепить. Ошибки уже в очереди повторения.",
                    "Solid start, though a few concepts need reinforcement. Misses are queued for review."
                )
            case .poor:
                return appState.tr(
                    "Сложные вопросы попались, ничего страшного. Заглянем в уроки и возьмём реванш?",
                    "Tricky questions showed up, no worries. Let's check the lessons and take a rematch?"
                )
            }
        }()

        return ScrollView {
            VStack(spacing: 16) {
                // Live animated Molti reaction stage + clear percentage grade badge
                VStack(spacing: 12) {
                    KeglResultScene(isSuccess: isGood, isPerfect: isPerfect, pct: pct)

                    HStack(spacing: 8) {
                        Text(grade.title(lang: appState.lang))
                            .font(.caption.weight(.bold))
                            .foregroundStyle(gradeColor)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(gradeColor.opacity(0.14), in: Capsule())

                        Text(grade.rangeLabel)
                            .font(.caption.weight(.semibold).monospacedDigit())
                            .foregroundStyle(.secondary)
                    }

                    VStack(spacing: 6) {
                        Text(headline)
                            .font(.title2.weight(.bold))
                            .multilineTextAlignment(.center)

                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, 8)

                    // Visual 4-tier grading scale
                    gradeScaleBar(active: grade, tint: gradeColor)
                        .padding(.top, 4)
                        .padding(.horizontal, 4)
                }
                .padding(.vertical, 16)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity)
                .surfaceCard(cornerRadius: 24)

                // 3 compact summary metric tiles
                HStack(spacing: 10) {
                    summaryMetricTile(
                        title: appState.tr("Верно", "Correct"),
                        value: "\(correctCount)/\(total)",
                        tint: gradeColor
                    )
                    summaryMetricTile(
                        title: appState.tr("Точность", "Accuracy"),
                        value: "\(pct)%",
                        tint: gradeColor
                    )
                    summaryMetricTile(
                        title: appState.tr("Стрик", "Streak"),
                        value: appState.isEn ? "\(appState.progress.streak.current)d" : "\(appState.progress.streak.current) дн.",
                        tint: BrandPalette.amber
                    )
                }

                // Compact question-by-question strip
                if !results.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(appState.tr("Ответы по шагам", "Question breakdown"))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)

                        FlowWrapLayout(spacing: 6) {
                            ForEach(Array(results.enumerated()), id: \.offset) { idx, ok in
                                ZStack {
                                    Circle()
                                        .fill((ok ? BrandPalette.success : BrandPalette.coral).opacity(0.16))
                                    Image(systemName: ok ? "checkmark" : "xmark")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(ok ? BrandPalette.success : BrandPalette.coral)
                                }
                                .frame(width: 26, height: 26)
                                .accessibilityLabel(appState.tr(
                                    "Вопрос \(idx + 1): \(ok ? "верно" : "ошибка")",
                                    "Question \(idx + 1): \(ok ? "correct" : "wrong")"
                                ))
                            }
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .surfaceCard(cornerRadius: 20)
                }

                // Study links & authoritative primary source articles (matching Mini App)
                let mistakes: [Question] = session.questions.enumerated().compactMap { idx, q in
                    (idx < results.count && !results[idx]) ? q : nil
                }
                let allLessons = appState.content?.bundle.lessons ?? []
                if !mistakes.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(appState.tr("Что подтянуть", "What to review"))
                            .font(.headline)
                        Text(appState.tr(
                            "Эти вопросы вернутся на повторение завтра. Пока можно открыть урок или первоисточник.",
                            "These questions will return for review tomorrow. Read the lesson or original source below."
                        ))
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                        ForEach(mistakes, id: \.id) { mq in
                            let relatedLesson = allLessons.first { l in
                                l.practice.contains(mq.id) || (l.track == mq.track && l.topics.contains(mq.topic))
                            }
                            VStack(alignment: .leading, spacing: 10) {
                                Text(mq.topic)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(Color.primary.opacity(0.06), in: Capsule())

                                if !mq.summary.isEmpty {
                                    Text(mq.summary)
                                        .font(.subheadline)
                                        .foregroundStyle(.primary)
                                }

                                if let lesson = relatedLesson {
                                    let relatedTrack = appState.content?.bundle.tracks.first { $0.id == lesson.track }
                                    NavigationLink {
                                        LessonView(lesson: lesson, track: relatedTrack)
                                    } label: {
                                        HStack(spacing: 10) {
                                            Image(systemName: "book.closed.fill")
                                                .foregroundStyle(BrandPalette.accent)
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(appState.tr("Урок в учебнике", "Handbook lesson"))
                                                    .font(.caption2.weight(.semibold))
                                                    .foregroundStyle(.secondary)
                                                Text(lesson.title)
                                                    .font(.subheadline.weight(.semibold))
                                                    .foregroundStyle(.primary)
                                                    .multilineTextAlignment(.leading)
                                            }
                                            Spacer()
                                            Image(systemName: "chevron.right")
                                                .font(.caption.weight(.semibold))
                                                .foregroundStyle(.tertiary)
                                        }
                                        .padding(12)
                                        .background(BrandPalette.accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    }
                                    .buttonStyle(.plain)
                                }

                                ForEach(mq.links, id: \.url) { link in
                                    if let url = URL(string: link.url) {
                                        Link(destination: url) {
                                            HStack(spacing: 8) {
                                                Text(link.title)
                                                    .font(.footnote.weight(.medium))
                                                    .foregroundStyle(BrandPalette.accent)
                                                    .multilineTextAlignment(.leading)
                                                Spacer()
                                                Image(systemName: "arrow.up.right.square")
                                                    .font(.footnote)
                                                    .foregroundStyle(BrandPalette.accent)
                                            }
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 10)
                                            .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                        }
                                    }
                                }
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .surfaceCard(cornerRadius: 20)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    let uniqueLinks = session.questions.flatMap(\.links).reduce(into: [SourceLink]()) { acc, item in
                        if !acc.contains(where: { $0.url == item.url }) { acc.append(item) }
                    }.prefix(6)
                    if !uniqueLinks.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(appState.tr("Почитать по теме", "Further reading"))
                                .font(.headline)
                            ForEach(Array(uniqueLinks), id: \.url) { link in
                                if let url = URL(string: link.url) {
                                    Link(destination: url) {
                                        HStack(spacing: 8) {
                                            Text(link.title)
                                                .font(.footnote.weight(.medium))
                                                .foregroundStyle(BrandPalette.accent)
                                                .multilineTextAlignment(.leading)
                                            Spacer()
                                            Image(systemName: "arrow.up.right.square")
                                                .font(.footnote)
                                                .foregroundStyle(BrandPalette.accent)
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 10)
                                        .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    }
                                }
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .surfaceCard(cornerRadius: 20)
                    }
                }

                if case .diagnostic = session.mode, let bundle = appState.content?.bundle {
                    let summary = DiagnosticEngine.score(
                        bundle: bundle,
                        tracks: session.questions.map(\.track),
                        answers: results,
                        lang: appState.lang
                    )
                    VStack(spacing: 12) {
                        Text(summary.levelTitle)
                            .font(.title3.weight(.bold))
                            .foregroundStyle(BrandPalette.indigo)
                        Text(summary.levelSummary)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)

                        SkillRadarChart(
                            entries: summary.axes.map {
                                RadarAxisEntry(id: $0.id, label: $0.shortLabel, value: Double($0.pct) / 100.0)
                            }
                        )
                    }
                    .padding(16)
                    .surfaceCard(cornerRadius: 22)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .sheet(isPresented: $showShareSheet) {
            if let img = shareImage {
                ShareSheetView(items: [
                    img,
                    appState.tr(
                        "Мой результат в Molti: \(pct)% (\(grade.title(lang: appState.lang)))",
                        "My Molti score: \(pct)% (\(grade.title(lang: appState.lang)))"
                    ),
                ])
            }
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) {
                HStack(spacing: 10) {
                    // Share result button
                    Button {
                        Haptics.tap()
                        let card = QuizResultShareCard(
                            userName: appState.resolvedDisplayName,
                            avatarKey: appState.progress.keglAvatar,
                            customAvatar: appState.customAvatarImage,
                            modeTitle: session.mode.title(lang: appState.lang),
                            correct: correctCount,
                            total: total,
                            pct: pct,
                            grade: grade,
                            streakDays: appState.progress.streak.current,
                            lang: appState.lang
                        )
                        if let rendered = ShareCardRenderer.render(card) {
                            shareImage = rendered
                            showShareSheet = true
                        }
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                            .font(.headline)
                            .frame(width: 32, height: 24)
                            .padding(.vertical, 6)
                    }
                    .adaptiveGlassButton(prominent: false)
                    .accessibilityLabel(appState.tr("Поделиться результатом", "Share result"))

                    if grade == .poor {
                        Button {
                            Haptics.tap()
                            restartSession()
                        } label: {
                            Label(appState.tr("Пройти ещё раз", "Try again"), systemImage: "arrow.counterclockwise")
                                .font(.headline)
                                .frame(maxWidth: .infinity, minHeight: 24)
                                .padding(.vertical, 6)
                        }
                        .adaptiveGlassButton(prominent: true)
                        .tint(BrandPalette.accent)
                    } else {
                        Button {
                            Haptics.tap()
                            dismiss()
                        } label: {
                            Text(appState.tr("Продолжить", "Continue"))
                                .font(.headline)
                                .frame(maxWidth: .infinity, minHeight: 24)
                                .padding(.vertical, 6)
                        }
                        .adaptiveGlassButton(prominent: true)
                        .tint(BrandPalette.accent)
                    }
                }

                if grade == .poor {
                    Button {
                        Haptics.tap()
                        dismiss()
                    } label: {
                        Text(appState.tr("Закрыть", "Close"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, minHeight: 38)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .background(.ultraThinMaterial)
        }
    }

    private func gradeScaleBar(active: QuizGrade, tint: Color) -> some View {
        let tiers: [(QuizGrade, String)] = [
            (.poor, appState.tr("0–49%", "0–49%")),
            (.fair, appState.tr("50–69%", "50–69%")),
            (.good, appState.tr("70–89%", "70–89%")),
            (.excellent, appState.tr("90–100%", "90–100%")),
        ]
        return HStack(spacing: 4) {
            ForEach(tiers, id: \.0.rawValue) { tier, range in
                let isCurrent = tier == active
                VStack(spacing: 4) {
                    Capsule()
                        .fill(isCurrent ? tint : Color.primary.opacity(0.10))
                        .frame(height: isCurrent ? 6 : 4)
                    Text(range)
                        .font(.system(size: 10, weight: isCurrent ? .bold : .regular).monospacedDigit())
                        .foregroundStyle(isCurrent ? tint : .secondary)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func summaryMetricTile(title: String, value: String, tint: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.headline.weight(.bold).monospacedDigit())
                .foregroundStyle(tint)
            Text(title)
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .surfaceCard(cornerRadius: 18)
    }

    private func restartSession() {
        currentIndex = 0
        results = []
        isFinished = false
        prepareState(for: question)
    }

    // MARK: - State transitions

    private func prepareState(for q: Question) {
        isSubmitted = false
        shuffledOptionIndices = Array((q.options ?? []).indices).shuffled()
        selectedChoice = nil
        selectedMulti = []
        orderItems = (q.items ?? []).shuffled()
        if orderItems == (q.items ?? []), orderItems.count > 1 {
            orderItems.swapAt(0, 1)
        }
        let pairs = q.pairs ?? []
        matchRightOptions = pairs.compactMap { $0.last }.shuffled()
        matchAssignments = [:]
        activeMatchLeft = pairs.first?.first
        let minVal = q.min ?? 0
        let maxVal = q.max ?? 100
        let stepVal = max(0.1, q.step ?? 1)
        let mid = (minVal + maxVal) / 2.0
        sliderValue = (mid / stepVal).rounded() * stepVal
        selectedZones = []
    }

    private func submitCurrent() {
        guard !isSubmitted else { return }
        let ok: Bool = {
            switch question.kind {
            case .choice, .imageChoice:
                return QuestionEvaluator.evaluateChoice(question: question, selectedIndex: selectedChoice ?? -1)
            case .multi:
                return QuestionEvaluator.evaluateMulti(question: question, selectedIndices: selectedMulti)
            case .order:
                return QuestionEvaluator.evaluateOrder(question: question, orderedItems: orderItems)
            case .match:
                return QuestionEvaluator.evaluateMatch(question: question, assignments: matchAssignments)
            case .slider:
                return QuestionEvaluator.evaluateSlider(question: question, value: sliderValue)
            case .hotspot:
                return QuestionEvaluator.evaluateHotspot(question: question, tappedZone: selectedZones.first ?? "")
            case .spot:
                return QuestionEvaluator.evaluateSpot(question: question, selectedZones: selectedZones)
            }
        }()

        lastCorrect = ok
        isSubmitted = true
        results.append(ok)
        if ok {
            Haptics.success()
            SoundService.shared.play(.correct)
        } else {
            Haptics.error()
            SoundService.shared.play(.wrong)
        }

        let qid = question.id
        Task { await appState.recordAnswer(questionId: qid, correct: ok) }
    }

    private func advance() {
        Haptics.tap()
        if currentIndex + 1 < session.questions.count {
            currentIndex += 1
            prepareState(for: question)
        } else {
            isFinished = true
            let correctCount = results.filter { $0 }.count
            let pct = Int(round(Double(correctCount) / Double(max(1, results.count)) * 100))
            let grade = QuizGrade.from(pct: pct)
            if grade.isHappyKegl {
                Haptics.milestone()
                SoundService.shared.play(.lessonComplete)
            } else {
                Haptics.error()
                SoundService.shared.play(.quizPoor)
            }
            Task { await appState.recordQuizCompletion(perfect: pct == 100) }
            if case .diagnostic = session.mode, let bundle = appState.content?.bundle {
                let summary = DiagnosticEngine.score(
                    bundle: bundle,
                    tracks: session.questions.map(\.track),
                    answers: results,
                    lang: appState.lang
                )
                Task { await appState.saveDiagnostic(summary) }
            }
        }
    }

    private func formatNumber(_ value: Double) -> String {
        if value.truncatingRemainder(dividingBy: 1) == 0 {
            return String(Int(value))
        }
        return String(format: "%.1f", value)
    }
}

/// Simple wrapping layout for match-pair chips.
private struct FlowWrapLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxW = proposal.width ?? 320
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowH: CGFloat = 0
        for sub in subviews {
            let s = sub.sizeThatFits(.unspecified)
            if x + s.width > maxW && x > 0 {
                x = 0
                y += rowH + spacing
                rowH = 0
            }
            x += s.width + spacing
            rowH = max(rowH, s.height)
        }
        return CGSize(width: maxW, height: y + rowH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowH: CGFloat = 0
        for sub in subviews {
            let s = sub.sizeThatFits(.unspecified)
            if x + s.width > bounds.maxX && x > bounds.minX {
                x = bounds.minX
                y += rowH + spacing
                rowH = 0
            }
            sub.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            x += s.width + spacing
            rowH = max(rowH, s.height)
        }
    }
}

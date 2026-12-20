import PhotosUI
import SwiftUI
import UXTrainerCore

/// Native Apple-HIG–aligned 3-step onboarding:
/// 1. Clean Apple-style Welcome screen (app mascot + 3 borderless icon-and-copy rows, no card clutter).
/// 2. Unified profile setup (avatar + PhotosPicker, clean name input, realistic 5 / 10 / 20 Q daily goal).
/// 3. Optional Telegram Mini App sync with clear visual bridge & guilt-free skip.
struct OnboardingView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.colorScheme) private var colorScheme

    @State private var step: Int = 0
    @State private var displayName: String = ""
    @State private var selectedAvatar: String = "KeglMint"
    @State private var selectedGoal: Int = 5
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var linkCode: String = ""
    @FocusState private var isNameFocused: Bool
    @FocusState private var isCodeFocused: Bool

    private let avatarPresets: [(asset: String, ru: String, en: String)] = [
        ("KeglMint", "Аватар Мята", "Mint avatar"),
        ("KeglBlue", "Аватар Синий", "Blue avatar"),
        ("KeglYellow", "Аватар Жёлтый", "Yellow avatar"),
        ("KeglNight", "Аватар Зима", "Winter avatar"),
    ]
    private let totalSteps = 3

    var body: some View {
        ZStack {
            AmbientBackdrop()

            // Subtle atmospheric glow at top
            RadialGradient(
                colors: [
                    (step == 2 ? BrandPalette.ice : BrandPalette.accent).opacity(colorScheme == .dark ? 0.18 : 0.10),
                    .clear,
                ],
                center: .top,
                startRadius: 16,
                endRadius: 320
            )
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.35), value: step)

            VStack(spacing: 0) {
                topBar

                TabView(selection: $step) {
                    welcomeStage
                        .tag(0)
                    identityAndPaceStage
                        .tag(1)
                    telegramSyncStage
                        .tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.snappy(duration: 0.3), value: step)

                bottomActionBar
            }
        }
        .onChange(of: selectedPhotoItem) { _, newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self) {
                    await appState.setCustomAvatar(data: data)
                    selectedAvatar = "custom"
                }
            }
        }
    }

    // MARK: - Minimal Top Bar

    private var topBar: some View {
        HStack(spacing: 12) {
            if step > 0 {
                Button {
                    Haptics.select()
                    dismissKeyboard()
                    withAnimation(.snappy(duration: 0.28)) {
                        step -= 1
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(appState.tr("Назад", "Back"))
            } else {
                Color.clear.frame(width: 44, height: 44)
            }

            Spacer()

            HStack(spacing: 6) {
                ForEach(0..<totalSteps, id: \.self) { idx in
                    Capsule()
                        .fill(idx <= step ? BrandPalette.accent : Color.primary.opacity(0.16))
                        .frame(width: idx == step ? 24 : 7, height: 5)
                        .animation(.snappy(duration: 0.28), value: step)
                }
            }

            Spacer()

            Button {
                let next: AppLanguage = appState.isEn ? .ru : .en
                Task { await appState.setLanguage(next) }
            } label: {
                Text(appState.isEn ? "RU" : "EN")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 11)
                    .frame(minHeight: 32)
                    .background(Color.primary.opacity(0.08), in: Capsule())
            }
            .buttonStyle(.plain)
            .frame(minWidth: 44, minHeight: 44)
            .accessibilityLabel(appState.tr("Сменить язык", "Switch language"))
        }
        .padding(.horizontal, 12)
        .padding(.top, 4)
    }

    // MARK: - Step 1: Apple-HIG Welcome Splash (Borderless Editorial)

    private var welcomeStage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                // Hero Emblem + Title (centered Apple style)
                VStack(spacing: 16) {
                    Image("KeglMint")
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 84, height: 84)
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.10), lineWidth: 0.75)
                        )
                        .shadow(color: BrandPalette.accent.opacity(0.24), radius: 20, y: 8)

                    VStack(spacing: 8) {
                        Text(appState.tr("Добро пожаловать\nв UX-тренажёр", "Welcome to\nUX Trainer"))
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)

                        Text(appState.tr(
                            "Бесплатный оффлайн-тренажёр для продуктовых дизайнеров без рекламы.",
                            "A free, ad-free offline practice app for product designers."
                        ))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 20)

                // 3 clean borderless Apple-style feature rows
                VStack(alignment: .leading, spacing: 22) {
                    welcomePoint(
                        icon: "bolt.fill",
                        tint: BrandPalette.accent,
                        title: appState.tr("Практика на реальных кейсах", "Practice on real scenarios"),
                        detail: appState.tr(
                            "1 586 вопросов и 8 механик: поиск ошибок на макетах, порядок шагов и разбор дилемм.",
                            "1,586 questions across 8 mechanics: layout spot checks, ordering flows, and design tradeoffs."
                        )
                    )
                    welcomePoint(
                        icon: "book.closed.fill",
                        tint: BrandPalette.indigo,
                        title: appState.tr("Учебник с первоисточниками", "Textbook backed by primary sources"),
                        detail: appState.tr(
                            "174 урока по 25 темам с опорой на NN/g, Apple HIG, Material 3, W3C и Figma.",
                            "174 lessons across 25 topics grounded in NN/g, Apple HIG, Material 3, W3C, and Figma."
                        )
                    )
                    welcomePoint(
                        icon: "flame.fill",
                        tint: BrandPalette.amber,
                        title: appState.tr("Умное повторение и прогресс", "Spaced repetition and progress"),
                        detail: appState.tr(
                            "Ошибки возвращаются по расписанию, а радар навыков и награды фиксируют рост.",
                            "Mistakes return on schedule while your skill radar and awards track your growth."
                        )
                    )
                }
                .padding(.horizontal, 8)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .scrollIndicators(.hidden)
    }

    private func welcomePoint(icon: String, tint: Color, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title3.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 36, height: 36)
                .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - Step 2: Profile & Realistic Daily Goal (Unified Alignment)

    private var identityAndPaceStage: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 6) {
                    Text(appState.tr("Настрой профиль", "Set up your profile"))
                        .font(.title.weight(.bold))
                        .multilineTextAlignment(.center)
                    Text(appState.tr(
                        "Имя, аватар и дневная цель. Всё можно изменить позже.",
                        "Your name, avatar, and daily goal. Editable anytime."
                    ))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                }
                .padding(.top, 10)

                // Interactive Avatar + 4 clean circular presets (no noisy text captions)
                VStack(spacing: 16) {
                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                        ZStack(alignment: .bottomTrailing) {
                            AvatarView(
                                avatarKey: selectedAvatar,
                                customImage: appState.customAvatarImage,
                                size: 92,
                                isCircle: true
                            )
                            .shadow(color: BrandPalette.accent.opacity(0.20), radius: 14, y: 6)

                            Image(systemName: "camera.fill")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.white)
                                .frame(width: 30, height: 30)
                                .background(BrandPalette.accent, in: Circle())
                                .overlay(Circle().strokeBorder(Color(.systemBackground), lineWidth: 2.5))
                                .offset(x: 2, y: 2)
                        }
                    }
                    .accessibilityLabel(appState.tr("Загрузить фото из галереи", "Choose photo from library"))

                    HStack(spacing: 14) {
                        ForEach(avatarPresets, id: \.asset) { preset in
                            let isSelected = selectedAvatar == preset.asset
                            Button {
                                Haptics.select()
                                withAnimation(.snappy(duration: 0.2)) {
                                    selectedAvatar = preset.asset
                                }
                            } label: {
                                Image(preset.asset)
                                    .interpolation(.none)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 46, height: 46)
                                    .clipShape(Circle())
                                    .scaleEffect(isSelected ? 1.10 : 1.0)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(
                                                isSelected ? BrandPalette.accent : Color.primary.opacity(0.12),
                                                lineWidth: isSelected ? 2.5 : 0.75
                                            )
                                    )
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(appState.tr(preset.ru, preset.en))
                            .accessibilityAddTraits(isSelected ? .isSelected : [])
                        }
                    }
                }

                // Name field
                VStack(alignment: .leading, spacing: 8) {
                    Text(appState.tr("Имя или никнейм", "Name or nickname"))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 4)

                    TextField(
                        appState.tr("Например, Даниил", "e.g. Alex"),
                        text: $displayName
                    )
                    .focused($isNameFocused)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .font(.body.weight(.medium))
                    .padding(.horizontal, 14)
                    .frame(height: 50)
                    .surfaceCard(cornerRadius: 16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(isNameFocused ? BrandPalette.accent : .clear, lineWidth: 1.6)
                    )
                }

                // Realistic Daily Goal selector (5 / 10 / 20 questions)
                VStack(alignment: .leading, spacing: 8) {
                    Text(appState.tr("Цель на день", "Daily goal"))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 4)

                    HStack(spacing: 10) {
                        paceTile(
                            questions: 5,
                            title: appState.tr("5 вопр.", "5 Qs"),
                            subtitle: appState.tr("Лёгкий", "Light")
                        )
                        paceTile(
                            questions: 10,
                            title: appState.tr("10 вопр.", "10 Qs"),
                            subtitle: appState.tr("Обычный", "Regular")
                        )
                        paceTile(
                            questions: 20,
                            title: appState.tr("20 вопр.", "20 Qs"),
                            subtitle: appState.tr("Серьёзный", "Serious")
                        )
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
    }

    private func paceTile(questions: Int, title: String, subtitle: String) -> some View {
        let isSelected = selectedGoal == questions
        return Button {
            Haptics.select()
            withAnimation(.snappy(duration: 0.2)) {
                selectedGoal = questions
            }
        } label: {
            VStack(spacing: 4) {
                Text(title)
                    .font(.headline.weight(.bold).monospacedDigit())
                    .foregroundStyle(isSelected ? BrandPalette.accent : .primary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(isSelected ? BrandPalette.accent : .secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .surfaceCard(cornerRadius: 16)
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(isSelected ? BrandPalette.accent : .clear, lineWidth: 1.8)
            )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: - Step 3: Optional Telegram Sync Bridge

    private var telegramSyncStage: some View {
        ScrollView {
            VStack(spacing: 22) {
                HStack(spacing: 18) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color(red: 0.17, green: 0.67, blue: 0.93), Color(red: 0.13, green: 0.62, blue: 0.85)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(width: 64, height: 64)
                        Image(systemName: "paperplane.fill")
                            .font(.title2.weight(.bold))
                            .foregroundStyle(.white)
                    }

                    Image(systemName: "arrow.left.arrow.right")
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(BrandPalette.accent)

                    AvatarView(
                        avatarKey: selectedAvatar,
                        customImage: appState.customAvatarImage,
                        size: 64,
                        isCircle: false
                    )
                }
                .padding(.top, 24)

                VStack(spacing: 8) {
                    Text(appState.tr("Синхронизация с Telegram", "Sync with Telegram"))
                        .font(.title.weight(.bold))
                        .multilineTextAlignment(.center)

                    Text(appState.tr(
                        "Если ты уже занимался в мини-аппе @uxuitrainer_bot, перенесём твой стрик, календарь и ответы.",
                        "Already practicing in @uxuitrainer_bot? Bring over your streak, calendar, and answer history."
                    ))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(2)
                }

                VStack(spacing: 12) {
                    if appState.isTelegramLinked {
                        HStack(spacing: 10) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.title3)
                                .foregroundStyle(BrandPalette.success)
                            Text(appState.tr("Telegram успешно подключён!", "Telegram linked successfully!"))
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                        }
                        .padding(14)
                        .surfaceCard(cornerRadius: 18)
                    } else {
                        Link(destination: TelegramSyncService.botLinkURL) {
                            HStack(spacing: 8) {
                                Image(systemName: "paperplane.fill")
                                    .font(.footnote.weight(.semibold))
                                Text(appState.tr("Получить код в @uxuitrainer_bot", "Get code in @uxuitrainer_bot"))
                                    .font(.subheadline.weight(.semibold))
                            }
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(
                                LinearGradient(
                                    colors: [Color(red: 0.08, green: 0.49, blue: 0.75), Color(red: 0.05, green: 0.41, blue: 0.64)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                ),
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                            )
                            .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)

                        HStack(spacing: 8) {
                            TextField(appState.tr("6-значный код", "6-digit code"), text: $linkCode)
                                .keyboardType(.numberPad)
                                .textContentType(.oneTimeCode)
                                .focused($isCodeFocused)
                                .font(.subheadline.monospacedDigit())
                                .padding(.horizontal, 14)
                                .frame(height: 48)
                                .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .onChange(of: linkCode) { _, newValue in
                                    let cleaned = String(newValue.filter(\.isNumber).prefix(6))
                                    if cleaned != newValue { linkCode = cleaned }
                                }

                            Button {
                                isCodeFocused = false
                                let code = linkCode
                                linkCode = ""
                                Task { await appState.linkWithTelegram(code: code) }
                            } label: {
                                Text(appState.isSyncing ? "..." : appState.tr("Связать", "Link"))
                                    .font(.subheadline.weight(.semibold))
                                    .padding(.horizontal, 18)
                                    .frame(height: 48)
                                    .background(
                                        linkCode.count == 6 ? BrandPalette.accent : Color(.tertiarySystemFill),
                                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    )
                                    .foregroundStyle(linkCode.count == 6 ? .white : .secondary)
                            }
                            .buttonStyle(.plain)
                            .disabled(linkCode.count != 6 || appState.isSyncing)
                        }

                        if let err = appState.syncError {
                            Text(err)
                                .font(.caption)
                                .foregroundStyle(BrandPalette.coral)
                        }
                    }
                }
                .padding(12)
                .surfaceCard(cornerRadius: 24)

                Label(
                    appState.tr(
                        "Этот шаг необязателен. Подключить Telegram можно в любой момент в Настройках.",
                        "This step is optional. You can connect Telegram anytime in Settings."
                    ),
                    systemImage: "gearshape"
                )
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
    }

    // MARK: - Floating Bottom CTA (No heavy gray bar)

    private var bottomActionBar: some View {
        VStack(spacing: 8) {
            if step < totalSteps - 1 {
                Button {
                    Haptics.tap()
                    dismissKeyboard()
                    withAnimation(.snappy(duration: 0.28)) {
                        step += 1
                    }
                } label: {
                    Text(step == 0
                         ? appState.tr("Продолжить", "Continue")
                         : appState.tr("Дальше", "Next"))
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .adaptiveGlassButton(prominent: true)
                .tint(BrandPalette.accent)
            } else {
                Button {
                    dismissKeyboard()
                    Task {
                        await appState.completeOnboarding(
                            displayName: displayName,
                            avatar: selectedAvatar,
                            dailyGoal: selectedGoal
                        )
                    }
                } label: {
                    Text(appState.isTelegramLinked
                         ? appState.tr("Перейти к тренировкам", "Start practicing")
                         : appState.tr("Пропустить и начать", "Skip and start"))
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .adaptiveGlassButton(prominent: true)
                .tint(BrandPalette.accent)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 16)
    }

    private func dismissKeyboard() {
        isNameFocused = false
        isCodeFocused = false
    }
}

/// Serious 50-question UX Theory Exam intro sheet.
struct ExamIntroSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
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

                            Text(appState.tr("Экзамен по теории UX", "UX Theory Exam"))
                                .font(.title2.weight(.bold))
                                .multilineTextAlignment(.center)

                            Text(appState.tr(
                                "Серьёзная проверка теоретической базы по всем 25 темам тренажёра.",
                                "A thorough check of your UX theory across all 25 topics."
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
                                value: "25",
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
                                "Экзамен измеряет только теоретическую базу UX/UI, гайдлайнов и Figma. Он показывает сильные стороны и зоны роста на 6-осевом радаре, но не заменяет реальный продуктовый опыт и не присваивает рабочий грейд.",
                                "This exam measures theoretical knowledge of UX/UI, platform guidelines, and Figma. It highlights your strengths and growth areas on the 6-axis radar, and is not a substitute for real-world job seniority."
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
                    VStack(spacing: 0) {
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
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 10)
                }
            }
            .navigationTitle(appState.tr("Экзамен", "Exam"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.subheadline.weight(.semibold))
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

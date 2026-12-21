import SwiftUI
import UXTrainerCore

struct SettingsView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @State private var showResetConfirm = false

    var body: some View {
        let goalBinding = Binding<Int>(
            get: { appState.progress.streak.dailyGoal },
            set: { newGoal in Task { await appState.setDailyGoal(newGoal) } }
        )

        let soundsEnabledBinding = Binding<Bool>(
            get: { appState.progress.soundsEnabled },
            set: { newVal in Task { await appState.setSoundsEnabled(newVal) } }
        )

        let languageBinding = Binding<AppLanguage>(
            get: { appState.progress.language },
            set: { newLang in Task { await appState.setLanguage(newLang) } }
        )

        let reminderEnabledBinding = Binding<Bool>(
            get: { appState.progress.remindersEnabled },
            set: { newVal in
                Task {
                    await appState.setReminder(
                        enabled: newVal,
                        hour: appState.progress.reminderHour,
                        minute: appState.progress.reminderMinute
                    )
                }
            }
        )

        let timeBinding = Binding<Date>(
            get: {
                Calendar.current.date(
                    from: DateComponents(hour: appState.progress.reminderHour, minute: appState.progress.reminderMinute)
                ) ?? .now
            },
            set: { newDate in
                let comps = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                Task {
                    await appState.setReminder(
                        enabled: appState.progress.remindersEnabled,
                        hour: comps.hour ?? 20,
                        minute: comps.minute ?? 0
                    )
                }
            }
        )

        NavigationStack {
            Form {
                // MARK: - 1. Telegram Sync (Clean Native Row -> Dedicated Sync View)
                Section {
                    NavigationLink {
                        TelegramSyncSettingsView()
                    } label: {
                        HStack(spacing: 12) {
                            TelegramBadge(size: 34, cornerRadius: 9)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(appState.tr("Синхронизация с Telegram", "Telegram Sync"))
                                    .font(.subheadline.weight(.semibold))
                                if appState.isTelegramLinked {
                                    HStack(spacing: 5) {
                                        Circle()
                                            .fill(BrandPalette.success)
                                            .frame(width: 6, height: 6)
                                        Text(linkedDisplayName)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                } else {
                                    Text(appState.tr("Общий стрик и прогресс с ботом", "Share streak and progress with bot"))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            if !appState.isTelegramLinked {
                                Text(appState.tr("Выкл.", "Off"))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                } header: {
                    Text(appState.tr("Аккаунт и облако", "Account & Cloud"))
                }

                // MARK: - 2. Visual Theme Picker
                Section(appState.tr("Оформление", "Appearance")) {
                    HStack(spacing: 10) {
                        ForEach(AppAppearance.allCases) { mode in
                            ThemePreviewTile(
                                mode: mode,
                                lang: appState.lang,
                                isSelected: appState.progress.appearance == mode
                            ) {
                                Task { await appState.setAppearance(mode) }
                            }
                        }
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                }

                // MARK: - 3. Language, Habit, Sound & Notifications
                Section {
                    Picker(selection: languageBinding) {
                        ForEach(AppLanguage.allCases) { option in
                            Text(option.title(in: appState.lang)).tag(option)
                        }
                    } label: {
                        HStack(spacing: 12) {
                            SettingsIconBadge(systemName: "globe", color: BrandPalette.indigo)
                            Text(appState.tr("Язык", "Language"))
                        }
                    }
                    .tint(.secondary)

                    Stepper(value: goalBinding, in: 3...20) {
                        HStack(spacing: 12) {
                            SettingsIconBadge(systemName: "flame.fill", color: Color(red: 0.92, green: 0.48, blue: 0.05))
                            VStack(alignment: .leading, spacing: 1) {
                                Text(appState.tr("Цель на день", "Daily goal"))
                                Text("\(appState.progress.streak.dailyGoal) \(appState.plural(appState.progress.streak.dailyGoal, ru: "вопрос", "вопроса", "вопросов", en: "question", "questions"))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .monospacedDigit()
                            }
                        }
                    }

                    Toggle(isOn: soundsEnabledBinding) {
                        HStack(spacing: 12) {
                            SettingsIconBadge(systemName: "speaker.wave.2.fill", color: BrandPalette.accent)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(appState.tr("Звуковые эффекты", "Sound effects"))
                                Text(appState.tr("Ответы, уроки и стрик", "Answers, lessons, and streaks"))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .tint(BrandPalette.accent)

                    Toggle(isOn: reminderEnabledBinding) {
                        HStack(spacing: 12) {
                            SettingsIconBadge(systemName: "bell.fill", color: BrandPalette.coral)
                            Text(appState.tr("Напоминания о стрике", "Streak reminders"))
                        }
                    }
                    .tint(BrandPalette.accent)

                    if appState.progress.remindersEnabled {
                        DatePicker(selection: timeBinding, displayedComponents: .hourAndMinute) {
                            HStack(spacing: 12) {
                                SettingsIconBadge(systemName: "clock.fill", color: BrandPalette.indigo)
                                Text(appState.tr("Время напоминания", "Reminder time"))
                            }
                        }
                    }
                } header: {
                    Text(appState.tr("Привычка, звук и уведомления", "Habit, Sound & Notifications"))
                } footer: {
                    Text(appState.tr(
                        "Локальные уведомления работают прямо на iPhone без серверов и без интернета.",
                        "Local notifications run directly on your iPhone with no servers or internet needed."
                    ))
                }

                // MARK: - 5. Community & Help (with real Telegram icons)
                Section(appState.tr("Сообщество и помощь", "Community & Help")) {
                    if let channelURL = URL(string: "https://t.me/daniiltyncherov") {
                        Link(destination: channelURL) {
                            HStack(spacing: 12) {
                                TelegramBadge(size: 30, cornerRadius: 7)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(appState.tr("Канал автора", "Author's Channel"))
                                        .foregroundStyle(Color(.label))
                                    Text("@daniiltyncherov")
                                        .font(.caption)
                                        .foregroundStyle(Color(.secondaryLabel))
                                }
                                Spacer()
                                Image(systemName: "arrow.up.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Color(.secondaryLabel))
                            }
                            .contentShape(Rectangle())
                        }
                        .tint(.primary)
                    }

                    if let botURL = URL(string: "https://t.me/uxuitrainer_bot") {
                        Link(destination: botURL) {
                            HStack(spacing: 12) {
                                TelegramBadge(size: 30, cornerRadius: 7)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(appState.tr("Мини-апп в Telegram", "Telegram Mini App"))
                                        .foregroundStyle(Color(.label))
                                    Text("@uxuitrainer_bot")
                                        .font(.caption)
                                        .foregroundStyle(Color(.secondaryLabel))
                                }
                                Spacer()
                                Image(systemName: "arrow.up.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Color(.secondaryLabel))
                            }
                            .contentShape(Rectangle())
                        }
                        .tint(.primary)
                    }

                    if let guideURL = URL(string: "https://github.com/cybertatar/ux-trainer-ios#readme") {
                        Link(destination: guideURL) {
                            HStack(spacing: 12) {
                                SettingsIconBadge(systemName: "arrow.clockwise.circle.fill", color: BrandPalette.ice)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(appState.tr("SideStore и автопереподпись", "SideStore & Auto-Refresh"))
                                        .foregroundStyle(Color(.label))
                                    Text(appState.tr("Инструкция и автоматизация", "Setup guide and Shortcuts automation"))
                                        .font(.caption)
                                        .foregroundStyle(Color(.secondaryLabel))
                                }
                                Spacer()
                                Image(systemName: "arrow.up.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Color(.secondaryLabel))
                            }
                            .contentShape(Rectangle())
                        }
                        .tint(.primary)
                    }
                }

                // MARK: - 6. Legal & Privacy
                Section(appState.tr("Правовая информация", "Legal & Privacy")) {
                    NavigationLink {
                        PrivacyInfoView()
                    } label: {
                        HStack(spacing: 12) {
                            SettingsIconBadge(systemName: "lock.shield.fill", color: BrandPalette.success)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(appState.tr("Конфиденциальность", "Privacy"))
                                Text(appState.tr("Оффлайн, без рекламы и трекеров", "Offline, no ads, no trackers"))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    Button(role: .destructive) {
                        showResetConfirm = true
                    } label: {
                        HStack(spacing: 12) {
                            SettingsIconBadge(systemName: "trash.fill", color: BrandPalette.coral)
                            Text(appState.tr("Сбросить локальный прогресс", "Reset local progress"))
                        }
                    }
                }

                // MARK: - 7. Editorial App Footer
                Section {
                    VStack(spacing: 6) {
                        Image("KeglMint")
                            .interpolation(.none)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 44, height: 44)
                            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .strokeBorder(Color.primary.opacity(0.10), lineWidth: 0.75)
                            )

                        Text(appState.tr("UX-тренажёр iOS", "UX Trainer iOS"))
                            .font(.footnote.weight(.semibold))

                        Text(appState.tr(
                            "Версия 1.0.0 (SideStore), автор: Даниил Тынчеров",
                            "Version 1.0.0 (SideStore) by Daniil Tyncherov"
                        ))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .listRowBackground(Color.clear)
                }
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(appState.tr("Настройки", "Settings"))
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
            .confirmationDialog(
                appState.tr("Сбросить весь локальный прогресс?", "Reset all local progress?"),
                isPresented: $showResetConfirm,
                titleVisibility: .visible
            ) {
                Button(appState.tr("Сбросить прогресс", "Reset progress"), role: .destructive) {
                    Task { await appState.resetProgress() }
                }
                Button(appState.tr("Отмена", "Cancel"), role: .cancel) {}
            }
        }
    }

    private var linkedDisplayName: String {
        if let username = appState.progress.telegramUsername, !username.isEmpty {
            return "@\(username)"
        }
        return appState.progress.telegramFirstName ?? appState.tr("Подключён", "Connected")
    }
}

// MARK: - Dedicated Telegram Sync Screen

private struct TelegramSyncSettingsView: View {
    @Environment(AppState.self) private var appState
    @State private var linkCode: String = ""
    @FocusState private var isCodeFocused: Bool

    var body: some View {
        Form {
            if appState.isTelegramLinked {
                Section {
                    HStack(spacing: 12) {
                        TelegramBadge(size: 40, cornerRadius: 11)
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(linkedName)
                                    .font(.headline.weight(.bold))
                                Circle()
                                    .fill(BrandPalette.success)
                                    .frame(width: 7, height: 7)
                            }
                            if let synced = appState.progress.lastSyncedAt {
                                Text(appState.tr(
                                    "Синхронизировано в \(synced.formatted(date: .omitted, time: .shortened))",
                                    "Synced at \(synced.formatted(date: .omitted, time: .shortened))"
                                ))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            } else {
                                Text(appState.tr("Связано с @uxuitrainer_bot", "Linked with @uxuitrainer_bot"))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(.vertical, 4)

                    Button {
                        Task { await appState.syncWithTelegram(silent: false) }
                    } label: {
                        HStack(spacing: 12) {
                            SettingsIconBadge(systemName: "arrow.triangle.2.circlepath", color: BrandPalette.accent)
                            Text(appState.isSyncing
                                 ? appState.tr("Синхронизация...", "Syncing...")
                                 : appState.tr("Синхронизировать сейчас", "Sync now"))
                                .foregroundStyle(Color(.label))
                            Spacer()
                            if appState.isSyncing {
                                ProgressView()
                            }
                        }
                    }
                    .disabled(appState.isSyncing)
                } footer: {
                    if let err = appState.syncError {
                        Text(err)
                            .foregroundStyle(BrandPalette.coral)
                    }
                }

                Section {
                    Button(role: .destructive) {
                        Task { await appState.unlinkTelegram() }
                    } label: {
                        HStack(spacing: 12) {
                            SettingsIconBadge(systemName: "rectangle.portrait.and.arrow.right", color: BrandPalette.coral)
                            Text(appState.tr("Отвязать Telegram", "Unlink Telegram"))
                        }
                    }
                }
            } else {
                Section {
                    VStack(spacing: 14) {
                        TelegramBadge(size: 56, cornerRadius: 16)
                        VStack(spacing: 5) {
                            Text(appState.tr("Синхронизация с ботом", "Sync with Telegram Bot"))
                                .font(.headline.weight(.bold))
                            Text(appState.tr(
                                "Объединим твой стрик, календарь, ответы и прочитанные уроки между iPhone и @uxuitrainer_bot.",
                                "Merge your streak, calendar, answers, and read lessons between iPhone and @uxuitrainer_bot."
                            ))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .listRowBackground(Color.clear)
                }

                Section {
                    Link(destination: TelegramSyncService.botLinkURL) {
                        HStack(spacing: 8) {
                            TelegramPlaneShape()
                                .fill(.white)
                                .frame(width: 15, height: 13)
                            Text(appState.tr("Получить код в @uxuitrainer_bot", "Get code in @uxuitrainer_bot"))
                                .font(.subheadline.weight(.semibold))
                        }
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .background(TelegramBadge.buttonGradient, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                    .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                    .listRowBackground(Color.clear)
                } header: {
                    Text(appState.tr("Шаг 1", "Step 1"))
                }

                Section {
                    HStack(spacing: 10) {
                        TextField(appState.tr("6-значный код", "6-digit code"), text: $linkCode)
                            .keyboardType(.numberPad)
                            .textContentType(.oneTimeCode)
                            .focused($isCodeFocused)
                            .font(.body.monospacedDigit())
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
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(
                                    linkCode.count == 6 ? BrandPalette.accent : Color(.tertiarySystemFill),
                                    in: Capsule()
                                )
                                .foregroundStyle(linkCode.count == 6 ? .white : .secondary)
                        }
                        .buttonStyle(.plain)
                        .disabled(linkCode.count != 6 || appState.isSyncing)
                    }
                } header: {
                    Text(appState.tr("Шаг 2", "Step 2"))
                } footer: {
                    if let err = appState.syncError {
                        Text(err)
                            .foregroundStyle(BrandPalette.coral)
                    } else {
                        Text(appState.tr(
                            "Код действует 10 минут и нужен только один раз.",
                            "The code is valid for 10 minutes and only needed once."
                        ))
                    }
                }
            }
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Telegram")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var linkedName: String {
        if let username = appState.progress.telegramUsername, !username.isEmpty {
            return "@\(username)"
        }
        return appState.progress.telegramFirstName ?? appState.tr("Подключён", "Connected")
    }
}

// MARK: - Reusable Settings Components

/// Authentic Telegram paper-plane vector silhouette.
private struct TelegramPlaneShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        var p = Path()
        // Outer wing silhouette
        p.move(to: CGPoint(x: w * 0.96, y: h * 0.06))
        p.addLine(to: CGPoint(x: w * 0.04, y: h * 0.44))
        p.addCurve(
            to: CGPoint(x: w * 0.05, y: h * 0.54),
            control1: CGPoint(x: -w * 0.01, y: h * 0.46),
            control2: CGPoint(x: -w * 0.01, y: h * 0.52)
        )
        p.addLine(to: CGPoint(x: w * 0.28, y: h * 0.62))
        p.addLine(to: CGPoint(x: w * 0.78, y: h * 0.26))
        p.addLine(to: CGPoint(x: w * 0.40, y: h * 0.68))
        p.addLine(to: CGPoint(x: w * 0.70, y: h * 0.92))
        p.addCurve(
            to: CGPoint(x: w * 0.80, y: h * 0.86),
            control1: CGPoint(x: w * 0.75, y: h * 0.96),
            control2: CGPoint(x: w * 0.79, y: h * 0.93)
        )
        p.addLine(to: CGPoint(x: w * 0.99, y: h * 0.13))
        p.addCurve(
            to: CGPoint(x: w * 0.96, y: h * 0.06),
            control1: CGPoint(x: w * 1.01, y: h * 0.08),
            control2: CGPoint(x: w * 0.99, y: h * 0.05)
        )
        p.closeSubpath()
        return p
    }
}

/// Official Telegram blue gradient icon badge.
private struct TelegramBadge: View {
    var size: CGFloat = 30
    var cornerRadius: CGFloat = 7

    static let gradient = LinearGradient(
        colors: [
            Color(red: 0.17, green: 0.67, blue: 0.93), // #2AABEE
            Color(red: 0.13, green: 0.62, blue: 0.85), // #229ED9
        ],
        startPoint: .top,
        endPoint: .bottom
    )

    /// WCAG AA–compliant (≥ 4.7:1 with white text) Telegram sky-blue button gradient.
    static let buttonGradient = LinearGradient(
        colors: [
            Color(red: 0.08, green: 0.49, blue: 0.75), // #147DC0
            Color(red: 0.05, green: 0.41, blue: 0.64), // #0E69A4
        ],
        startPoint: .top,
        endPoint: .bottom
    )

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(Self.gradient)
                .frame(width: size, height: size)

            TelegramPlaneShape()
                .fill(.white)
                .frame(width: size * 0.56, height: size * 0.48)
                .offset(x: -size * 0.03, y: size * 0.01)
        }
    }
}

/// Apple iOS Settings–style colored squircle icon badge.
private struct SettingsIconBadge: View {
    let systemName: String
    let color: Color

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(color.gradient)
                .frame(width: 30, height: 30)

            Image(systemName: systemName)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)
        }
    }
}

/// Visual mini-device preview tile for System / Light / Dark appearance selection.
private struct ThemePreviewTile: View {
    let mode: AppAppearance
    let lang: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack {
                    switch mode {
                    case .light:
                        miniMockup(isDark: false)
                    case .dark:
                        miniMockup(isDark: true)
                    case .system:
                        HStack(spacing: 0) {
                            miniMockup(isDark: false)
                                .frame(maxWidth: .infinity)
                                .clipped()
                            miniMockup(isDark: true)
                                .frame(maxWidth: .infinity)
                                .clipped()
                        }
                    }
                }
                .frame(height: 54)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(
                            isSelected ? BrandPalette.accent : Color.primary.opacity(0.12),
                            lineWidth: isSelected ? 2.2 : 0.75
                        )
                )

                HStack(spacing: 4) {
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption2)
                            .foregroundStyle(BrandPalette.accent)
                    }
                    Text(mode.title(in: lang))
                        .font(.caption.weight(isSelected ? .semibold : .regular))
                        .foregroundStyle(isSelected ? .primary : .secondary)
                }
            }
            .padding(8)
            .frame(maxWidth: .infinity)
            .background(
                Color(.secondarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(
                        isSelected ? BrandPalette.accent.opacity(0.45) : Color.primary.opacity(0.06),
                        lineWidth: 0.75
                    )
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(lang == "en" ? "Appearance" : "Оформление"): \(mode.title(in: lang))")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func miniMockup(isDark: Bool) -> some View {
        ZStack {
            (isDark ? Color(red: 0.10, green: 0.10, blue: 0.12) : Color(red: 0.94, green: 0.95, blue: 0.97))
            VStack(alignment: .leading, spacing: 5) {
                RoundedRectangle(cornerRadius: 3)
                    .fill(isDark ? Color.white.opacity(0.14) : Color.white)
                    .frame(height: 16)
                    .overlay(alignment: .leading) {
                        Circle()
                            .fill(BrandPalette.accent)
                            .frame(width: 7, height: 7)
                            .padding(.leading, 5)
                    }
                RoundedRectangle(cornerRadius: 3)
                    .fill(isDark ? Color.white.opacity(0.10) : Color.white)
                    .frame(height: 12)
            }
            .padding(5)
        }
    }
}

private struct PrivacyInfoView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(appState.tr("Приложение работает полностью оффлайн", "The app works completely offline"))
                    .font(AppFont.sectionTitle)

                Text(appState.tr(
                    "UX-тренажёр не собирает и не продаёт персональные данные. Весь прогресс, история ответов, стрик и настройки хранятся локально на iPhone. Если вы сами включите синхронизацию с Telegram, прогресс будет объединяться с вашим аккаунтом в @uxuitrainer_bot.",
                    "UX Trainer does not collect or sell personal data. All progress, answer history, streak, and settings are stored locally on your iPhone. If you opt in to Telegram Sync, your progress syncs with your @uxuitrainer_bot account."
                ))
                    .font(AppFont.body)
                    .foregroundStyle(.secondary)

                Text(appState.tr(
                    "В приложении нет рекламы, сторонних аналитических SDK и скрытых трекеров.",
                    "There are no ads, third-party analytics SDKs, or hidden trackers in the app."
                ))
                    .font(AppFont.body)
                    .foregroundStyle(.secondary)

                Text(appState.tr(
                    "Образовательный контент ссылается на открытые первоисточники (Nielsen Norman Group, Apple HIG, Material Design 3, W3C WCAG, Figma Help). Все права на оригинальные материалы принадлежат их авторам.",
                    "Educational content references open primary sources (Nielsen Norman Group, Apple HIG, Material Design 3, W3C WCAG, Figma Help). All rights to the original materials belong to their respective authors."
                ))
                    .font(AppFont.body)
                    .foregroundStyle(.secondary)
            }
            .padding(20)
        }
        .scrollIndicators(.hidden)
        .navigationTitle(appState.tr("Конфиденциальность", "Privacy"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

import SwiftUI
import UXTrainerCore

@main
struct UXTrainerApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(appState)
                .environment(\.locale, Locale(identifier: appState.lang))
                .preferredColorScheme(appState.preferredColorScheme)
                .task {
                    await appState.bootstrap()
                }
                .onContinueUserActivity("com.apple.corespotlightitem") { activity in
                    appState.handleSpotlightActivity(activity)
                }
                .onOpenURL { url in
                    appState.handleURL(url)
                }
        }
    }
}

struct RootTabView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        @Bindable var state = appState

        TabView(selection: $state.selectedTab) {
            Tab(appState.tr("Прогресс", "Progress"), systemImage: "chart.bar", value: AppTab.progress) {
                HomeView()
            }

            Tab(appState.tr("Темы", "Topics"), systemImage: "square.grid.2x2", value: AppTab.tracks) {
                TracksView()
            }

            Tab(appState.tr("Учебник", "Learn"), systemImage: "book", value: AppTab.learn) {
                RoadmapView()
            }

            Tab(value: AppTab.search, role: .search) {
                NavigationStack {
                    SearchTabView()
                }
                .searchable(text: $state.searchQuery, prompt: appState.tr("Урок или термин", "Lesson or term"))
            }
        }
        .adaptiveTabSearchActivation()
        .tint(BrandPalette.accent)
        .fullScreenCover(item: $state.activeQuiz) { session in
            QuizView(session: session)
                .environment(appState)
        }
        .sheet(isPresented: $state.showProfileSheet) {
            ProfileView()
                .environment(appState)
        }
        .sheet(isPresented: $state.showSettingsSheet) {
            SettingsView()
                .environment(appState)
        }
        .sheet(isPresented: $state.showExamIntroSheet) {
            ExamIntroSheet()
                .environment(appState)
        }
        .fullScreenCover(isPresented: Binding(
            get: { appState.isBootstrapped && !appState.progress.hasCompletedOnboarding },
            set: { _ in }
        )) {
            OnboardingView()
                .environment(appState)
                .environment(\.locale, Locale(identifier: appState.lang))
                .preferredColorScheme(appState.preferredColorScheme)
        }
        .sheet(isPresented: $state.showCalendarSheet) {
            NavigationStack {
                CalendarView()
                    .environment(appState)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button {
                                appState.showCalendarSheet = false
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.subheadline.weight(.semibold))
                            }
                            .accessibilityLabel("Закрыть")
                        }
                    }
            }
        }
        .sheet(item: $state.deepLinkedLesson) { lesson in
            NavigationStack {
                LessonView(lesson: lesson, track: appState.content?.trackById[lesson.track])
                    .environment(appState)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button {
                                appState.deepLinkedLesson = nil
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.subheadline.weight(.semibold))
                            }
                            .accessibilityLabel("Закрыть")
                        }
                    }
            }
        }
    }
}

private extension View {
    @ViewBuilder
    func adaptiveTabSearchActivation() -> some View {
        if #available(iOS 26.0, *) {
            self.tabViewSearchActivation(.searchTabSelection)
        } else {
            self
        }
    }
}

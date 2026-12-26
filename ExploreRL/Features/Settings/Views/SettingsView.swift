import SwiftUI

struct SettingsView: View {
    @Environment(\.openURL) private var openURL
    @Environment(\.usesPosters) private var usesPosters
    @Environment(\.scenePhase) private var scenePhase

    @State private var viewModel = SettingsViewModel()
    @State private var sheet: SettingsSheet?
    @State private var showsImporter = false
    @State private var showsIntroduction = false

    @AppStorage(AppPreferenceKeys.showExploreTab) private var showsLessons = true
    @AppStorage(AppPreferenceKeys.allowMultiEnvTraining) private var trainsSeveral = false
    @AppStorage(AppPreferenceKeys.interfaceStyle) private var interfaceStyle = InterfaceStyle.posters
    @AppStorage(AppPreferenceKeys.liveHeroContent) private var liveHeroContent = LiveHeroContent.environment
    @AppStorage(AppPreferenceKeys.showsChartWhenFolded) private var showsChartWhenFolded = false
    @AppStorage(AppPreferenceKeys.theme) private var theme = AppTheme.system
    @AppStorage(AppPreferenceKeys.showsTabLabels) private var showsTabLabels = true
    @AppStorage(AppPreferenceKeys.hasSeenOnboarding) private var hasSeenOnboarding = false

    var body: some View {
        ScrollView {
            Group {
                if usesPosters {
                    ModernSettingsContent(
                        viewModel: viewModel, showsLessons: $showsLessons,
                        trainsSeveral: $trainsSeveral, perform: perform)
                } else {
                    SimplifiedSettingsContent(
                        viewModel: viewModel, showsLessons: $showsLessons,
                        trainsSeveral: $trainsSeveral, perform: perform)
                }
            }
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
            .padding(.vertical, AppLayout.spacing)
        }
        .contentMargins(.horizontal, AppLayout.spacing, for: .scrollContent)
        .background(AppColor.paper)
        .navigationTitle("Settings")
        #if os(iOS)
            .navigationBarTitleDisplayMode(.large)
        #endif
        .onAppear { viewModel.refreshSessionCount() }
        .task(id: scenePhase) {
            while scenePhase == .active, !Task.isCancelled {
                if sheet != .systemCheck { viewModel.loadDeviceInfo(includesMLX: false) }
                do { try await Task.sleep(for: .seconds(5)) } catch { return }
            }
        }
        .modifier(
            SettingsPresentations(
                viewModel: viewModel, sheet: $sheet, showsImporter: $showsImporter,
                showsIntroduction: $showsIntroduction,
                onIntroductionFinished: { hasSeenOnboarding = true }))
    }

    private func perform(_ action: SettingsAction) {
        switch action {
        case .systemCheck: sheet = .systemCheck
        case .questions: sheet = .questions
        case .acknowledgements: sheet = .acknowledgements
        case .introduction: showsIntroduction = true
        case .importAgents: showsImporter = true
        case .exportAgents: Task { await viewModel.exportAllSessions() }
        case .deleteAgents: viewModel.deleteAllSavedAgents()
        case .contact: contactDeveloper()
        case .reset: resetPreferences()
        }
    }

    private func contactDeveloper() {
        guard
            let url = URL(
                string: "mailto:justin@justindaludado.com?subject=ExploreRL%20Feedback")
        else { return }
        openURL(url)
    }

    private func resetPreferences() {
        showsLessons = true
        trainsSeveral = false
        interfaceStyle = .posters
        theme = .system
        showsTabLabels = true
        liveHeroContent = .environment
        showsChartWhenFolded = false
        hasSeenOnboarding = false
    }
}

#Preview("Modern") {
    NavigationStack { SettingsView() }
        .environment(\.usesPosters, true)
}

#Preview("Simplified") {
    NavigationStack { SettingsView() }
}

import SwiftUI

struct ModernSystemCheckContent: View {
    let viewModel: SettingsViewModel
    let headline: SystemCheckHeadline

    var body: some View {
        StagePage(poster: .lunarLander) {
            header
        } sheet: {
            VStack(alignment: .leading, spacing: 30) {
                if check.speed != nil {
                    SystemCheckResults(check: check)
                }
                if !viewModel.slowdowns.isEmpty {
                    SystemCheckSlowdowns(slowdowns: viewModel.slowdowns)
                }
                SystemCheckDetails(info: viewModel.deviceInfo, speed: check.speed)
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, alignment: .leading)
        } title: { scroll in
            StageNavigationTitle(
                poster: .lunarLander, title: headline.title, activity: headline.detail,
                reward: nil, scroll: scroll)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(headline.title)
                .font(.app(.title).bold())
                .contentTransition(.numericText())
                .stageTitle()
            Text(headline.detail)
                .font(.app(.subheadline).weight(.medium))
                .opacity(0.85)
            ChipArt(showsTraces: false)
                .frame(width: 106, height: 138)
                .scaleEffect(1.25)
                .frame(maxWidth: .infinity)
                .frame(height: 190)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 24)
        #if os(macOS)
            .padding(.top, 24)
        #endif
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var check: SystemCheckViewModel { viewModel.systemCheck }
}

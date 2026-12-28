import Gymnazo
import SwiftUI

struct TrainingWorkspaceStage<StageMenu: View>: View {
    let id: String
    let env: any Env
    @Bindable var vm: TrainViewModel
    let content: TrainingStageContent
    let onOpenRun: (String) -> Void
    @ViewBuilder let menu: StageMenu
    @Environment(\.usesPosters) private var usesPosters
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reducesMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(alignment: .top) {
                TrainingStageTitle(
                    id: id, vm: vm, color: ink,
                    signal: usesPosters ? poster.signal : AppColor.brand)
                Spacer(minLength: 16)
                menu
                    .menuStyle(.button)
                    .buttonStyle(StageIconButtonStyle(ink: ink))
                    .menuIndicator(.hidden)
                    .labelStyle(.iconOnly)
                    .fixedSize()
            }
            .padding(.horizontal, 28)
            if content != .charts {
                preview
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.horizontal, 28)
                    .padding(.bottom, content == .picture ? 20 : 0)
            }
            if content != .picture {
                TrainingStageCharts(
                    state: vm.trainingState(for: id), algorithm: config.algorithm,
                    goal: env.spec?.rewardThreshold,
                    checkpoints: vm.runCheckpoints[id] ?? [],
                    isCompact: content == .pictureAndCharts
                )
                .id(id)
                .transition(chartsTransition)
            }
        }
        .padding(.top, 20)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            TrainingDetailBar(id: id, vm: vm, onOpenRun: onOpenRun)
            .environment(\.colorScheme, barColorScheme)
            .frame(maxWidth: 400)
            .padding(.horizontal, 28)
            .padding(.bottom, 24)
        }
        .background { backdrop.ignoresSafeArea() }
        .animation(reducesMotion ? nil : .smooth(duration: 0.4), value: content)
        .animation(.smooth(duration: 0.3), value: vm.isFinished(id))
    }

    @ViewBuilder
    private var preview: some View {
        if showsEnvironment {
            GeometryReader { proxy in
                EnvView(
                    env: env,
                    snapshot: vm.renderSnapshots[id],
                    renderVersion: vm.trainingState(for: id).renderVersion
                )
                .environment(\.previewMaximumHeight, proxy.size.height)
                .environment(\.previewMaximumScale, 2)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .id(id)
            }
        } else if usesPosters {
            Color.clear
        } else {
            EnvironmentPosterArt(poster: poster)
                .outlinedClip(in: .rect(cornerRadius: 30, style: .continuous))
        }
    }

    @ViewBuilder
    private var backdrop: some View {
        if !usesPosters {
            AppColor.paper
        } else if showsEnvironment || content != .picture {
            poster.background
        } else {
            EnvironmentPosterArt(poster: poster)
        }
    }

    private var barColorScheme: ColorScheme {
        guard usesPosters, content == .picture else { return colorScheme }
        return poster.usesDarkInk ? .light : .dark
    }

    private var chartsTransition: AnyTransition {
        .move(edge: .bottom).combined(with: .opacity)
    }

    private var showsEnvironment: Bool { config.renderDuringTraining }

    private var config: TrainingConfig { vm.trainingConfig(for: id) }

    private var ink: Color { usesPosters ? poster.ink : AppColor.ink }

    private var poster: EnvironmentPoster { EnvironmentPoster(environmentID: id) }
}

private struct StageIconButtonStyle: ButtonStyle {
    let ink: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.app(.body).weight(.semibold))
            .foregroundStyle(ink)
            .frame(width: 44, height: 44)
            .background(ink.opacity(configuration.isPressed ? 0.24 : 0.14), in: .circle)
            .contentShape(.circle)
    }
}

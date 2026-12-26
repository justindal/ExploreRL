import Gymnazo
import SwiftUI

struct LiveRunStage: View {
    let id: String
    let vm: TrainViewModel
    let isTraining: Bool
    let showsEnvironment: Bool
    @AppStorage(AppPreferenceKeys.liveHeroContent) private var preferred = LiveHeroContent.environment
    @AppStorage(AppPreferenceKeys.showsChartWhenFolded) private var showsChartWhenFolded = false
    @State private var snapshot: (any Sendable)?
    @State private var curve = RewardCurve(steps: [], rewards: [])
    @State private var pictureHeight: CGFloat?

    init?(id: String?, vm: TrainViewModel) {
        guard let id else { return nil }
        let state = vm.trainingState(for: id)
        let isRendering = vm.trainingConfig(for: id).renderDuringTraining
        switch state.status {
        case .idle:
            return nil
        case .training, .paused:
            showsEnvironment = isRendering
        case .completed, .failed:
            let hasFrame = isRendering && vm.renderSnapshots[id] != nil
            guard hasFrame || state.rewardHistory.count > 1 else { return nil }
            showsEnvironment = hasFrame
        }
        self.id = id
        self.vm = vm
        isTraining = state.status == .training
    }

    var body: some View {
        Group {
            switch content {
            case .environment: environmentPreview
            case .chart: chart
            }
        }
        .task(id: Sampling(id: id, content: content, isTraining: isTraining)) { await sample() }
    }

    @ViewBuilder
    private var environmentPreview: some View {
        if let snapshot, let env = vm.env(for: id) {
            EnvView(env: env, snapshot: snapshot)
                .stageSky(poster.sky)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { pictureHeight = $0 }
                .accessibilityElement()
                .accessibilityLabel("Live environment")
        } else {
            placeholder("Waiting for the first frame")
        }
    }

    @ViewBuilder
    private var chart: some View {
        if curve.average.count > 1 {
            LiveRewardChart(curve: curve, goal: vm.env(for: id)?.spec?.rewardThreshold, poster: poster)
                .modifier(LivePanel(height: pictureHeight, poster: poster))
        } else {
            placeholder("The chart starts after two episodes")
        }
    }

    private func placeholder(_ text: String) -> some View {
        Text(text)
            .font(.app(.subheadline).weight(.medium))
            .foregroundStyle(poster.ink.opacity(0.75))
            .multilineTextAlignment(.center)
            .modifier(LivePanel(height: pictureHeight, poster: poster))
    }

    private func sample() async {
        repeat {
            switch content {
            case .environment:
                snapshot = vm.renderSnapshots[id]
            case .chart:
                let state = vm.trainingState(for: id)
                let latest = RewardCurve(steps: state.rewardStepHistory, rewards: state.rewardHistory)
                if latest != curve { curve = latest }
            }
            try? await Task.sleep(for: content == .environment ? .milliseconds(50) : .seconds(1))
        } while isTraining && !Task.isCancelled
    }

    private var content: LiveHeroContent {
        showsEnvironment || isFolded ? preferred : .chart
    }

    private var isFolded: Bool {
        !vm.trainingConfig(for: id).renderDuringTraining && !showsChartWhenFolded
    }

    private var poster: EnvironmentPoster { EnvironmentPoster(environmentID: id) }
}

private struct LivePanel: ViewModifier {
    let height: CGFloat?
    let poster: EnvironmentPoster

    func body(content: Content) -> some View {
        panel
            .overlay {
                content
                    .padding(.horizontal, 24)
                    .padding(.bottom, 20)
            }
            .stageSky(poster.ink.opacity(0.08))
    }

    @ViewBuilder
    private var panel: some View {
        if let height {
            Color.clear.frame(height: height)
        } else {
            Color.clear.aspectRatio(1.5, contentMode: .fit)
        }
    }
}

private struct Sampling: Equatable {
    let id: String
    let content: LiveHeroContent
    let isTraining: Bool
}

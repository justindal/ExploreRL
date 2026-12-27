import SwiftUI

struct TrainingLengthSection: View {
    let viewModel: RunSettingsViewModel
    @State private var draggedScale: TrainingLengthScale?
    @Environment(\.usesPosters) private var usesPosters

    var body: some View {
        StepCountControl(
            title: "Training length", unit: "steps", caption: caption, steps: steps,
            position: scale.position(of: steps),
            limits: (
                viewModel.hasProgress
                    ? "\(scale.lower.formatted()) trained" : scale.lower.formatted(),
                scale.upper.formatted()
            ),
            poster: EnvironmentPoster(environmentID: viewModel.environmentID),
            onEnter: { viewModel.setTotalSteps(Int(min($0, 1e9).rounded())) },
            onMove: { viewModel.setTotalSteps(scale.steps(at: $0)) },
            onEditing: { viewModel.isAdjusting = $0 },
            onDragging: { isDragging in
                draggedScale = isDragging ? scale : nil
                viewModel.isAdjusting = isDragging
            })
    }

    private var steps: Int { viewModel.config.totalTimesteps }

    private var scale: TrainingLengthScale {
        draggedScale ?? TrainingLengthScale(steps: steps, trained: viewModel.trainedSteps)
    }

    private var caption: String? {
        if viewModel.hasProgress {
            let left = max(0, steps - viewModel.trainedSteps)
            return left == 0 ? "all trained" : "\(left.formatted()) to go"
        }
        guard let duration = viewModel.config.shortestDuration(from: 0), duration >= 60 else {
            return nil
        }
        return usesPosters
            ? "at least \(duration.roughDuration)"
            : "at least \(duration.roughDuration) with live view on"
    }
}

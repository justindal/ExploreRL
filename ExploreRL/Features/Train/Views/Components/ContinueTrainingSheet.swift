import SwiftUI

struct ContinueTrainingSheet: View {
    let id: String
    let vm: TrainViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var steps = 100_000
    @State private var draggedScale: TrainingLengthScale?
    @State private var errorMessage: String?

    var body: some View {
        FittedSheet(
            "Keep training",
            detail: "The agent picks up where it left off. The ones in your Library stay as they are."
        ) {
            StepCountControl(
                title: "Train for", unit: "more steps",
                caption: "\((trained + steps).formatted()) in total", steps: steps,
                position: scale.position(of: steps),
                limits: (scale.lower.formatted(), scale.upper.formatted()),
                poster: EnvironmentPoster(environmentID: id), isLive: true,
                onEnter: { setSteps($0) },
                onMove: { setSteps(Double(scale.steps(at: $0))) },
                onDragging: { draggedScale = $0 ? scale : nil })
            if let errorMessage {
                SheetError(message: errorMessage)
            }
            Button("Start training", action: start)
                .buttonStyle(.capsuleAction)
                .disabled(remaining == 0)
        }
        .onAppear {
            setSteps(
                Double(
                    EnvironmentDefaults.totalTimestepsDefault(
                        for: id, algorithm: vm.trainingConfig(for: id).algorithm)))
        }
    }

    private var trained: Int { vm.trainingState(for: id).currentTimestep }

    private var remaining: Int { max(0, TrainingLengthScale.maximumSteps - trained) }

    private var scale: TrainingLengthScale {
        draggedScale ?? TrainingLengthScale(steps: steps, trained: 0)
    }

    private func setSteps(_ value: Double) {
        steps = Int(min(max(1, value.rounded()), Double(max(1, remaining))))
    }

    private func start() {
        do {
            try vm.extendTraining(for: id, additionalTimesteps: steps)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

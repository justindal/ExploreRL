import SwiftUI

struct TrainingEvaluationSheet: View {
    let id: String
    let train: TrainViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.usesPosters) private var usesPosters
    @State private var flow = TrainingEvaluationViewModel()
    @State private var retry = 0

    var body: some View {
        EvaluationSheetContainer {
            if let snapshot = flow.snapshot {
                EvaluateDetailView(
                    session: snapshot.session, vm: flow.evaluation,
                    checkpointDirectory: snapshot.checkpointDirectory,
                    saving: EvaluationSaving(
                        savedName: flow.savedName, suggestedName: flow.suggestedName,
                        save: flow.save(name:)))
            } else {
                preparation
            }
        }
        .task(id: retry) { await flow.prepare(using: train, id: id) }
        .onDisappear { Task { await flow.close() } }
    }

    private var preparation: some View {
        Group {
            if let errorMessage = flow.errorMessage {
                ContentUnavailableView {
                    Label("The agent isn't ready", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(errorMessage)
                } actions: {
                    Button("Try Again") { retry += 1 }
                        .buttonStyle(.capsuleAction)
                        .fixedSize()
                }
                .background(AppColor.paper)
            } else {
                ProgressView()
                    .tint(palette.ink)
                    .accessibilityLabel("Getting the agent ready")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background { palette.background.ignoresSafeArea() }
            }
        }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Close", systemImage: "xmark") { dismiss() }
                    .tint(.primary)
            }
        }
    }

    private var palette: PlayPalette { PlayPalette(environmentID: id, usesPosters: usesPosters) }
}

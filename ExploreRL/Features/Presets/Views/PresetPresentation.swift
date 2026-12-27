import SwiftUI

private struct PresetPresentation: ViewModifier {
    let train: TrainViewModel
    let openEnvironment: (String) -> Void
    @Environment(\.environmentTitles) private var environmentTitles
    @State private var request: PresetRequest?
    @State private var presetToStart: EnvironmentPreset?
    @State private var errorMessage: String?

    func body(content: Content) -> some View {
        content
            .environment(
                \.savePreset,
                SavePresetAction {
                    request = .save(ComparedSettings($0), suggestedName: $0.name)
                }
            )
            .environment(\.trainWithPreset, TrainWithPresetAction(perform: startIfFree))
            .presetRequests($request)
            .errorAlert($errorMessage)
            .alert("Start over?", isPresented: isAsking, presenting: presetToStart) { preset in
                Button("Start Over", role: .destructive) { start(preset) }
                Button("Cancel", role: .cancel) {}
            } message: { preset in
                Text(
                    "This clears your current \(title(of: preset)) run to set up “\(preset.name)”. Saved agents are kept."
                )
            }
    }

    private func startIfFree(_ preset: EnvironmentPreset) {
        if train.hasRun(for: preset.environmentID) {
            presetToStart = preset
        } else {
            start(preset)
        }
    }

    private func start(_ preset: EnvironmentPreset) {
        Task {
            do {
                try await train.startOver(with: preset)
                openEnvironment(preset.environmentID)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func title(of preset: EnvironmentPreset) -> String {
        environmentTitles[preset.environmentID] ?? preset.environmentID
    }

    private var isAsking: Binding<Bool> {
        Binding(get: { presetToStart != nil }, set: { if !$0 { presetToStart = nil } })
    }
}

extension View {
    /// Lets any page save an agent's settings as a preset, or start a run with a preset.
    func presentsPresets(
        train: TrainViewModel, openEnvironment: @escaping (String) -> Void
    ) -> some View {
        modifier(PresetPresentation(train: train, openEnvironment: openEnvironment))
    }
}

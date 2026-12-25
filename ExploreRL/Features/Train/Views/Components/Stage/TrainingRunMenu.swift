import SwiftUI

struct TrainingRunMenu: View {
    let id: String
    @Bindable var vm: TrainViewModel
    @Binding var presentation: TrainingRunSheet?
    let onEditSettings: () -> Void
    let onReset: () -> Void

    var body: some View {
        TrainingRunMenuContent(
            id: id, availability: vm.menuAvailability(for: id), presentation: $presentation,
            onEditSettings: onEditSettings, onReset: onReset
        )
        .equatable()
    }
}

private struct TrainingRunMenuContent: View, Equatable {
    let id: String
    let availability: TrainingMenuAvailability
    @Binding var presentation: TrainingRunSheet?
    let onEditSettings: () -> Void
    let onReset: () -> Void

    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.id == rhs.id && lhs.availability == rhs.availability
    }

    var body: some View {
        Menu("More", systemImage: "ellipsis") {
            Button("Settings", systemImage: "slider.horizontal.3", action: onEditSettings)
            Button("Environment Info", systemImage: "info.circle") { presentation = .info }
            Section {
                Button("Evaluate This Run", systemImage: "play.circle") { presentation = .evaluation }
                    .disabled(!availability.canEvaluate)
                Button("Save Session", systemImage: "square.and.arrow.down") { presentation = .save }
                    .disabled(!availability.canSave)
                Button("Load Session", systemImage: "square.and.arrow.up") { presentation = .load }
                    .disabled(!availability.canLoad)
            }
            Button(
                "Reset Training", systemImage: "arrow.counterclockwise", role: .destructive,
                action: onReset
            )
            .keyboardShortcut("r", modifiers: [.command, .shift])
            .disabled(!availability.canReset)
        }
    }
}

import SwiftUI

struct TrainingRunMenu: View {
    let id: String
    @Bindable var vm: TrainViewModel
    @Binding var presentation: TrainingRunSheet?
    let onEditSettings: () -> Void
    let onReset: () -> Void

    var body: some View {
        TrainingRunMenuContent(
            id: id, availability: vm.menuAvailability(for: id),
            showsLiveView: vm.trainingConfig(for: id).renderDuringTraining,
            speed: vm.trainingConfig(for: id).renderFPS, presentation: $presentation,
            onChangeLiveView: { vm.changeLiveView(for: id, $0) },
            onEditSettings: onEditSettings, onReset: onReset
        )
        .equatable()
    }
}

private struct TrainingRunMenuContent: View, Equatable {
    let id: String
    let availability: TrainingMenuAvailability
    let showsLiveView: Bool
    let speed: Int
    @Binding var presentation: TrainingRunSheet?
    let onChangeLiveView: ((inout TrainingConfig) -> Void) -> Void
    let onEditSettings: () -> Void
    let onReset: () -> Void
    @Environment(\.openPlay) private var openPlay

    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.id == rhs.id && lhs.availability == rhs.availability
            && lhs.showsLiveView == rhs.showsLiveView && lhs.speed == rhs.speed
    }

    var body: some View {
        Menu("More", systemImage: "ellipsis") {
            Button("Settings", systemImage: "slider.horizontal.3", action: onEditSettings)
            Button("Environment Info", systemImage: "info.circle") { presentation = .info }
            if let game = PlayGame(environmentID: id) {
                Button("Play It Yourself", systemImage: "gamecontroller") { openPlay(game) }
            }
            Section {
                Toggle("Live View", systemImage: "eye", isOn: liveView)
                if showsLiveView {
                    Picker(selection: liveViewSpeed) {
                        ForEach(LiveViewSpeed.choices(including: speed), id: \.self) { speed in
                            Text(LiveViewSpeed.title(speed)).tag(speed)
                        }
                    } label: {
                        Label("Speed", systemImage: "gauge.with.needle")
                        Text(LiveViewSpeed.title(speed))
                    }
                    .pickerStyle(.menu)
                }
            }
            .disabled(!availability.canChangeLiveView)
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

    private var liveView: Binding<Bool> {
        Binding(
            get: { showsLiveView },
            set: { value in onChangeLiveView { $0.renderDuringTraining = value } })
    }

    private var liveViewSpeed: Binding<Int> {
        Binding(
            get: { speed },
            set: { value in onChangeLiveView { $0.renderFPS = value } })
    }
}

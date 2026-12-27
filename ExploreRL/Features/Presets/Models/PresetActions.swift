import SwiftUI

struct SavePresetAction {
    var perform: (SavedSession) -> Void = { _ in }

    func callAsFunction(_ session: SavedSession) { perform(session) }
}

struct TrainWithPresetAction {
    var perform: (EnvironmentPreset) -> Void = { _ in }

    func callAsFunction(_ preset: EnvironmentPreset) { perform(preset) }
}

extension EnvironmentValues {
    @Entry var savePreset = SavePresetAction()
    @Entry var trainWithPreset = TrainWithPresetAction()
}

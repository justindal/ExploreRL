import Foundation

nonisolated enum PresetError: LocalizedError, Equatable {
    case damaged
    case newerVersion
    case unknownEnvironment
    case runIsBusy

    var errorDescription: String? {
        switch self {
        case .damaged: "This file isn't a preset, or it's damaged."
        case .newerVersion:
            "This preset was made with a newer version of ExploreRL. Update the app to use it."
        case .unknownEnvironment:
            "This preset is for an environment that this version of ExploreRL doesn't have."
        case .runIsBusy: "The current run is still being saved. Try again in a moment."
        }
    }
}

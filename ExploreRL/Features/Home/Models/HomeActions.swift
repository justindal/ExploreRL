struct HomeActions {
    let openEnvironment: (String) -> Void
    let openLibrary: () -> Void
    let continueTraining: (SavedSession) -> Void
    let evaluate: (SavedSession) -> Void
}

struct HomeActions {
    let openEnvironment: (String, HomeRun.Source) -> Void
    let openLibrary: () -> Void
    let continueTraining: (SavedSession, HomeRun.Source) -> Void
    let evaluate: (SavedSession) -> Void
}

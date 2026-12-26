struct RecentRunActions {
    let load: (SavedSession) -> Void
    let evaluate: (SavedSession) -> Void
    let keep: (SavedSession) -> Void
    let update: (SavedSession, SavedSession) -> Void
    let compare: (SavedSession) -> Void
    let delete: (SavedSession) -> Void
    let parent: (SavedSession) -> SavedSession?
}

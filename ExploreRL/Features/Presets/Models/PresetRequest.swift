enum PresetRequest {
    case create(environmentID: String?)
    case edit(EnvironmentPreset)
    case rename(EnvironmentPreset)
    case save(ComparedSettings, suggestedName: String)
    case delete(EnvironmentPreset)
    case importFile
}

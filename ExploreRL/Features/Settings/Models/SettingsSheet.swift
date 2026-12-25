enum SettingsSheet: Identifiable {
    case systemCheck
    case questions
    case acknowledgements

    var id: Self { self }
}

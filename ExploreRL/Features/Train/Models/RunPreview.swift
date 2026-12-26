struct RunPreview: Equatable {
    enum Control: Equatable {
        case contentPicker
        case chartButton
    }

    let isRendering: Bool
    let isActive: Bool
    let showsEnvironment: Bool
    let showsChartWhenFolded: Bool

    var isFolded: Bool { !isRendering && !(isActive && showsChartWhenFolded) }

    var control: Control? {
        guard isActive else { return nil }
        guard isRendering else { return .chartButton }
        return showsEnvironment ? .contentPicker : nil
    }
}

import Foundation
import Gymnazo
import Observation

@MainActor
@Observable
final class RunSettingsViewModel {
    let environmentID: String
    let train: TrainViewModel
    let isDraft: Bool

    private(set) var config: TrainingConfig
    private(set) var settings: [String: SettingValue]
    private(set) var isApplying = false
    var applyError: String?
    var sheet: RunSettingsSheet? {
        didSet { if sheet != oldValue { finishEditing() } }
    }
    var showsPresets = false
    var isAdjusting = false {
        didSet { if isAdjusting != oldValue { resetWhenReady() } }
    }

    private var appliedConfig: TrainingConfig
    private var appliedSettings: [String: SettingValue]
    private var draftAlgorithms: [AlgorithmType]?
    private var draftGoal: Double?
    private var texts: [RunSettingField: String] = [:]
    @ObservationIgnored private var needsReset = false
    @ObservationIgnored private var resetTask: Task<Void, Never>?

    init(environmentID: String, train: TrainViewModel) {
        self.environmentID = environmentID
        self.train = train
        isDraft = false
        let config = train.trainingConfig(for: environmentID)
        let settings = train.settings(for: environmentID)
        self.config = config
        self.settings = settings
        appliedConfig = config
        appliedSettings = settings
    }

    /// Edits a preset's settings without touching a run.
    init(draft preset: EnvironmentPreset) {
        environmentID = preset.environmentID
        train = TrainViewModel()
        isDraft = true
        var config = preset.config
        config.renderDuringTraining = false
        self.config = config
        settings = preset.completeSettings
        appliedConfig = config
        appliedSettings = preset.completeSettings
    }

    var trainedSteps: Int { train.trainingState(for: environmentID).currentTimestep }

    var hasProgress: Bool { trainedSteps > 0 }

    var hasFinished: Bool {
        train.trainingState(for: environmentID).hasFinished(totalTimesteps: config.totalTimesteps)
    }

    var isLocked: Bool {
        train.trainingTasks[environmentID] != nil
            || train.snapshottingEnvs.contains(environmentID)
            || isApplying || (hasProgress && train.isResetting(id: environmentID))
    }

    var canChangeLiveView: Bool {
        !isApplying && train.canChangeLiveView(for: environmentID)
    }

    var isTraining: Bool { train.trainingTasks[environmentID] != nil }

    var environmentTitle: String {
        train.env(for: environmentID)?.spec?.displayName ?? environmentID
    }

    var environmentGoal: Double? {
        isDraft ? draftGoal : train.environmentGoal(for: environmentID)
    }

    var availableAlgorithms: [AlgorithmType] {
        if isDraft { return draftAlgorithms ?? [config.algorithm] }
        guard let env = train.env(for: environmentID) else { return AlgorithmType.allCases }
        return train.availableAlgorithms(for: environmentID, env: env)
    }

    var environmentDefinitions: [SettingDefinition] {
        EnvSettingsConfig.settings(for: environmentID).filter {
            RunSettingVisibility.shows(environment: $0.id, settings: settings)
        }
    }

    var offersMetroPresets: Bool {
        hasProgress && environmentID == MetroRunnerSettings.id && config.algorithm == .ppo
    }

    private var observesImages: Bool {
        if isDraft { return environmentDefinitions.contains(where: \.shapesObservations) }
        return train.env(for: environmentID).map { ObservationKind.hasImages(in: $0.observationSpace) }
            ?? false
    }

    func edit(_ change: (inout TrainingConfig) -> Void) {
        guard !isLocked else { return }
        var next = config
        change(&next)
        guard next != config else { return }
        config = next
        applyIfPossible()
    }

    func editLiveView(_ change: (inout TrainingConfig) -> Void) {
        guard canChangeLiveView else { return }
        change(&config)
        change(&appliedConfig)
        train.changeLiveView(for: environmentID, change)
    }

    func editCheckpoints(_ change: (inout CheckpointSettings) -> Void) {
        guard canChangeLiveView else { return }
        change(&config.checkpoints)
        change(&appliedConfig.checkpoints)
        train.changeCheckpoints(for: environmentID, change)
    }

    func editEarlyStopping(_ change: (inout EarlyStopSettings) -> Void) {
        guard canChangeLiveView else { return }
        change(&config.earlyStopping)
        change(&appliedConfig.earlyStopping)
        if !isDraft { train.changeEarlyStopping(for: environmentID, change) }
    }

    func editSettings(_ change: (inout [String: SettingValue]) -> Void) {
        guard !isLocked, !hasProgress else { return }
        var next = settings
        change(&next)
        guard next != settings else { return }
        settings = next
        applyIfPossible()
    }

    func selectAlgorithm(_ algorithm: AlgorithmType) {
        guard !hasProgress, algorithm != config.algorithm else { return }
        texts = [:]
        edit { config in
            let previous = config.algorithm
            config.algorithm = algorithm
            config.adoptDefaults(for: environmentID, replacing: previous)
        }
    }

    func setTotalSteps(_ steps: Int) {
        let steps = min(TrainingLengthScale.maximumSteps, max(1, trainedSteps, steps))
        edit { $0.totalTimesteps = steps }
    }

    func applyPreset(_ preset: MetroRunnerTrainingPreset) {
        edit { $0 = preset.applying(to: $0, currentStep: trainedSteps) }
    }

    var compared: ComparedSettings {
        ComparedSettings(environmentID: environmentID, config: config, environment: settings)
    }

    func canUse(_ preset: EnvironmentPreset) -> Bool {
        !hasProgress && !isLocked && preset.environmentID == environmentID
            && availableAlgorithms.contains(preset.config.algorithm)
    }

    func use(_ preset: EnvironmentPreset) {
        guard canUse(preset) else { return }
        texts = [:]
        config = preset.config.keepingViewOptions(of: config)
        settings = preset.completeSettings
        if settings != appliedSettings { train.forgetRandomMap(for: environmentID) }
        applyIfPossible()
    }

    func loadDraft() async {
        guard isDraft, draftAlgorithms == nil else { return }
        draftGoal = await Gymnazo.registry()[environmentID]?.rewardThreshold
        let contract = try? await EnvValueContract.load(id: environmentID, options: EnvOptions())
        guard let algorithms = contract?.algorithms, algorithms.contains(config.algorithm) else {
            return
        }
        draftAlgorithms = algorithms
    }

    func resetToDefaults() {
        guard !hasProgress, !isLocked else { return }
        texts = [:]
        editSettings { settings in
            for definition in EnvSettingsConfig.settings(for: environmentID) {
                settings[definition.id] = definition.defaultValue
            }
        }
        edit { config in
            config = EnvironmentDefaults.config(for: environmentID)
            guard let first = availableAlgorithms.first,
                !availableAlgorithms.contains(config.algorithm)
            else { return }
            config.algorithm = first
            config.totalTimesteps = EnvironmentDefaults.totalTimestepsDefault(
                for: environmentID, algorithm: first)
        }
    }

    func syncWithRun() {
        guard config == appliedConfig else { return }
        config = train.trainingConfig(for: environmentID)
        appliedConfig = config
    }

    func startOver() {
        texts = [:]
        config = train.trainingConfig(for: environmentID)
        appliedConfig = config
        settings = train.settings(for: environmentID)
        appliedSettings = settings
        updateRunPermission()
    }
}

extension RunSettingsViewModel {
    func isEditable(_ field: RunSettingField) -> Bool {
        guard !isLocked else { return false }
        guard hasProgress else { return true }
        guard case .hyperparameter(let id) = field else { return false }
        return TrainingEdits.editableIDs(for: config.algorithm).contains(id)
    }

    func control(for field: RunSettingField) -> RunSettingControl? {
        switch field {
        case .hyperparameter(let id):
            hyperparameter(id).map { RunSettingControl($0, config: config) }
        case .environment("seed"):
            .seed(
                title: "Environment seed",
                detail: "Repeats the same starting positions and maps in every run.")
        case .environment(let id):
            environmentDefinition(id).map(RunSettingControl.init)
        case .runSeed:
            .seed(
                title: "Run seed",
                detail: "Repeats the agent's random choices and its starting network.")
        }
    }

    func number(for field: RunSettingField) -> Double {
        Self.number(for: field, config: config, settings: settings)
    }

    func setNumber(_ value: Double, for field: RunSettingField) {
        guard value.isFinite, case .number(let format)? = control(for: field)?.kind else { return }
        let value = format.limited(value)
        switch field {
        case .hyperparameter(let id):
            guard let definition = hyperparameter(id) else { return }
            edit { config in
                let next: HyperparameterValue
                switch definition.type {
                case .float: next = .float(Float(value))
                case .int: next = .whole(Int(value))
                default: next = .number(value)
                }
                HyperparameterAccessor.set(next, id: id, on: &config)
            }
        case .environment(let id):
            editSettings { $0[id] = format.isWhole ? .int(Int(value)) : .float(Float(value)) }
        case .runSeed:
            break
        }
    }

    func flag(for field: RunSettingField) -> Bool {
        switch field {
        case .hyperparameter(let id): HyperparameterAccessor(config: config).boolValue(for: id)
        case .environment(let id): settings[id]?.boolValue ?? false
        case .runSeed: false
        }
    }

    func setFlag(_ value: Bool, for field: RunSettingField) {
        switch field {
        case .hyperparameter(let id):
            edit { HyperparameterAccessor.setBool(id: id, value: value, on: &$0) }
        case .environment(let id):
            editSettings { $0[id] = .bool(value) }
        case .runSeed:
            break
        }
    }

    func text(for field: RunSettingField) -> String {
        if let text = texts[field] { return text }
        switch field {
        case .hyperparameter(let id):
            return HyperparameterAccessor(config: config).stringValue(for: id)
                .replacing(", ", with: ",").replacing(",", with: ", ")
        case .environment(let id): return settings[id]?.stringValue ?? ""
        case .runSeed: return config.seed
        }
    }

    func setText(_ value: String, for field: RunSettingField) {
        guard isEditable(field), value != text(for: field) else { return }
        texts[field] = value
        if message(for: field) == nil {
            let value = value.trimmingCharacters(in: .whitespacesAndNewlines)
            switch field {
            case .hyperparameter(let id):
                edit { HyperparameterAccessor.setString(id: id, value: value, on: &$0) }
            case .environment(let id):
                editSettings { $0[id] = .string(value) }
            case .runSeed:
                edit { $0.seed = value }
            }
        }
        updateRunPermission()
    }

    func message(for field: RunSettingField) -> String? {
        SettingValidation.message(for: field.settingID, text: text(for: field))
    }

    func valueText(for field: RunSettingField) -> String {
        guard let control = control(for: field) else { return "" }
        switch control.kind {
        case .number(let format): return format.style.text(number(for: field))
        case .toggle: return flag(for: field) ? "On" : "Off"
        case .choice: return RunSettingControl.optionTitle(text(for: field))
        case .text(let prompt):
            let text = text(for: field)
            return text.isEmpty ? prompt : text.contains("\n") ? "Custom" : text
        }
    }

    private func hyperparameter(_ id: String) -> HyperparameterDefinition? {
        HyperparameterConfig.definitions(for: config.algorithm).first { $0.id == id }
    }

    private func environmentDefinition(_ id: String) -> SettingDefinition? {
        EnvSettingsConfig.settings(for: environmentID).first { $0.id == id }
    }

    private static func number(
        for field: RunSettingField, config: TrainingConfig, settings: [String: SettingValue]
    ) -> Double {
        switch field {
        case .hyperparameter(let id):
            let accessor = HyperparameterAccessor(config: config)
            guard let definition = HyperparameterConfig.definitions(for: config.algorithm)
                .first(where: { $0.id == id })
            else { return 0 }
            switch accessor.value(for: definition) {
            case .number(let value): return value
            case .float(let value): return Double(decimal: value)
            case .whole(let value): return Double(value)
            case .flag, .text: return 0
            }
        case .environment(let id):
            switch settings[id] {
            case .float(let value): return Double(decimal: value)
            case .int(let value): return Double(value)
            default: return 0
            }
        case .runSeed:
            return 0
        }
    }
}

extension RunSettingsViewModel {
    var baselineConfig: TrainingConfig {
        guard !hasProgress else { return appliedConfig }
        var defaults = EnvironmentDefaults.config(for: environmentID)
        defaults.algorithm = config.algorithm
        defaults.totalTimesteps = EnvironmentDefaults.totalTimestepsDefault(
            for: environmentID, algorithm: config.algorithm)
        return defaults
    }

    var topics: [RunSettingTopic] { RunSettingTopic.topics(for: config.algorithm) }

    var editableTopics: [RunSettingTopic] { topics.filter { !hasProgress || isAdjustable($0) } }

    var fixedTopics: [RunSettingTopic] { topics.filter { hasProgress && !isAdjustable($0) } }

    func sections(for sheet: RunSettingsSheet) -> [RunSettingFieldSection] {
        switch sheet {
        case .topic(let topic):
            let known = Set(HyperparameterConfig.definitions(for: config.algorithm).map(\.id))
            return topic.sections.compactMap { section in
                let fields = section.settingIDs
                    .filter {
                        known.contains($0)
                            && RunSettingVisibility.shows(
                                hyperparameter: $0, config: config, observesImages: observesImages)
                    }
                    .map(RunSettingField.hyperparameter)
                return fields.isEmpty
                    ? nil : RunSettingFieldSection(title: section.title, fields: fields)
            }
        case .environment(let id):
            return [RunSettingFieldSection(title: nil, fields: [.environment(id)])]
        case .observations:
            let fields = environmentDefinitions.filter(\.shapesObservations)
                .map { RunSettingField.environment($0.id) }
            return [RunSettingFieldSection(title: nil, fields: fields)]
        case .wholeEnvironment:
            let fields = environmentDefinitions.filter { $0.id != "seed" }
                .map { RunSettingField.environment($0.id) }
            return [RunSettingFieldSection(title: nil, fields: fields)]
        case .seeds:
            return [
                RunSettingFieldSection(title: nil, fields: [.runSeed, .environment("seed")])
            ]
        case .earlyStopping:
            return []
        }
    }

    func isChanged(_ field: RunSettingField) -> Bool {
        let baseline = baselineConfig
        switch field {
        case .hyperparameter(let id):
            guard let definition = hyperparameter(id) else { return false }
            return HyperparameterAccessor(config: config).value(for: definition)
                != HyperparameterAccessor(config: baseline).value(for: definition)
        case .environment(let id):
            return !hasProgress && settings[id] != environmentDefinition(id)?.defaultValue
        case .runSeed:
            return config.seed != baseline.seed
        }
    }

    func changedFields(in sheet: RunSettingsSheet) -> [RunSettingField] {
        sections(for: sheet).flatMap(\.fields).filter(isChanged)
    }

    func restoreTitle(for sheet: RunSettingsSheet) -> String? {
        guard sections(for: sheet).flatMap(\.fields).contains(where: isEditable) else { return nil }
        let action = hasProgress ? "Undo" : "Back to default"
        let changed = changedFields(in: sheet)
        guard let first = changed.first else { return action }
        guard changed.count == 1 else { return hasProgress ? "Undo changes" : "Back to defaults" }
        if first == .hyperparameter("netArch") {
            return "\(action), \(RunSettingTopic.network.summary(for: baselineConfig))"
        }
        guard case .number(let format)? = control(for: first)?.kind else { return action }
        let value = Self.number(
            for: first, config: baselineConfig, settings: defaultSettings)
        return "\(action), \(format.style.text(value))"
    }

    func restore(_ sheet: RunSettingsSheet) {
        let changed = changedFields(in: sheet)
        let baseline = HyperparameterAccessor(config: baselineConfig)
        let ids: [String] =
            if case .topic(let topic) = sheet { topic.settingIDs } else { [] }
        changed.forEach { texts[$0] = nil }
        edit { config in
            for id in ids {
                guard let definition = hyperparameter(id) else { continue }
                HyperparameterAccessor.set(baseline.value(for: definition), id: id, on: &config)
            }
            if changed.contains(.runSeed) { config.seed = baseline.config.seed }
        }
        editSettings { settings in
            for case .environment(let id) in changed { settings[id] = defaultSettings[id] }
        }
        updateRunPermission()
    }

    var changeCount: Int {
        guard hasProgress, config != appliedConfig else { return 0 }
        let general = [
            config.totalTimesteps != appliedConfig.totalTimesteps,
        ].count { $0 }
        let fields = HyperparameterConfig.definitions(for: config.algorithm)
            .count { isChanged(.hyperparameter($0.id)) }
        return max(1, general + fields)
    }

    var seedSummary: String {
        let seeds = [text(for: .runSeed), text(for: .environment("seed"))].filter { !$0.isEmpty }
        return switch seeds.count {
        case 0: "Random"
        case 1: seeds[0]
        default: seeds[0] == seeds[1] ? seeds[0] : seeds.joined(separator: " and ")
        }
    }

    var environmentSummary: String {
        let changed = environmentDefinitions
            .filter { $0.id != "seed" && settings[$0.id] != $0.defaultValue }
        return switch changed.count {
        case 0: "Defaults"
        case 1: "\(changed[0].label) \(valueText(for: .environment(changed[0].id)))"
        default: "\(changed.count) changed"
        }
    }

    var hasEnvironmentSettings: Bool { environmentDefinitions.contains { $0.id != "seed" } }

    func title(for sheet: RunSettingsSheet) -> String {
        switch sheet {
        case .topic(let topic): topic.title
        case .environment(let id): environmentDefinition(id)?.label ?? id
        case .observations: "Observations"
        case .wholeEnvironment: "Environment"
        case .seeds: "Seed"
        case .earlyStopping: "Early stopping"
        }
    }

    func explanation(for sheet: RunSettingsSheet) -> String? {
        switch sheet {
        case .topic(let topic): topic.explanation(for: config.algorithm)
        case .environment(let id): environmentDefinition(id)?.description
        case .observations: "What the agent sees of each frame."
        case .wholeEnvironment: "How the environment was set up when this run started."
        case .seeds: "Use the same numbers again to repeat a run. Leave them empty for random ones."
        case .earlyStopping:
            "Ends a run before its last step, as soon as one of these happens. You can still keep training after that."
        }
    }

    var observationSummary: String {
        let size = settings["obs_size"]?.intValue ?? 84
        let resizes = settings["obs_resize"]?.boolValue ?? true
        return resizes ? "\(size) × \(size)" : "Full size"
    }

    private var defaultSettings: [String: SettingValue] {
        EnvSettingsConfig.defaults(for: environmentID)
    }

    private func isAdjustable(_ topic: RunSettingTopic) -> Bool {
        !TrainingEdits.editableIDs(for: config.algorithm).isDisjoint(with: topic.settingIDs)
    }
}

extension RunSettingsViewModel {
    func applyChanges() async {
        guard hasProgress, !isLocked, config != appliedConfig else { return }
        isApplying = true
        defer { isApplying = false }
        do {
            try await train.applyContinuationConfig(config, for: environmentID)
            appliedConfig = config
            train.invalidSettingsEnvs.remove(environmentID)
            train.unappliedSettingsEnvs.remove(environmentID)
        } catch {
            applyError = error.localizedDescription
        }
    }

    func discardChanges() {
        texts = [:]
        edit { $0 = appliedConfig }
        updateRunPermission()
    }

    var hasInvalidText: Bool { texts.keys.contains { message(for: $0) != nil } }

    func close() {
        guard !isDraft else { return }
        resetTask?.cancel()
        resetTask = nil
        train.invalidSettingsEnvs.remove(environmentID)
        if needsReset {
            Task { await resetIfIdle() }
        } else {
            train.unappliedSettingsEnvs.remove(environmentID)
        }
    }

    private func finishEditing() {
        texts = [:]
        updateRunPermission()
        resetWhenReady()
    }

    private func applyIfPossible() {
        updateRunPermission()
        guard !hasProgress, !isDraft else { return }
        var didApply = false
        if settings != appliedSettings {
            for (key, value) in settings {
                train.updateSetting(for: environmentID, key: key, value: value)
            }
            appliedSettings = settings
            didApply = true
        }
        if config != appliedConfig {
            train.updateTrainingConfig(for: environmentID) { $0 = config }
            appliedConfig = config
            didApply = true
        }
        guard didApply else { return }
        needsReset = true
        train.unappliedSettingsEnvs.insert(environmentID)
        resetWhenReady()
    }

    private func updateRunPermission() {
        guard !isLocked, !isDraft else { return }
        if hasInvalidText {
            train.invalidSettingsEnvs.insert(environmentID)
        } else {
            train.invalidSettingsEnvs.remove(environmentID)
        }
        guard hasProgress else { return }
        if config == appliedConfig {
            train.unappliedSettingsEnvs.remove(environmentID)
        } else {
            train.unappliedSettingsEnvs.insert(environmentID)
        }
    }

    private func resetWhenReady() {
        resetTask?.cancel()
        resetTask = nil
        guard needsReset, sheet == nil, !isAdjusting else { return }
        resetTask = Task {
            do { try await Task.sleep(for: .milliseconds(250)) } catch { return }
            Task { await resetIfIdle() }
        }
    }

    private func resetIfIdle() async {
        guard train.trainingTasks[environmentID] == nil,
            !train.snapshottingEnvs.contains(environmentID),
            !train.isResetting(id: environmentID), !hasProgress
        else { return }
        needsReset = false
        await train.resetTraining(for: environmentID)
        guard !needsReset else {
            resetWhenReady()
            return
        }
        train.unappliedSettingsEnvs.remove(environmentID)
    }
}

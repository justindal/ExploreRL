import Foundation

enum RunSettingField: Hashable, Identifiable {
    case hyperparameter(String)
    case environment(String)
    case runSeed

    var id: Self { self }

    var settingID: String {
        switch self {
        case .hyperparameter(let id), .environment(let id): id
        case .runSeed: "seed"
        }
    }
}

struct RunSettingFieldSection: Identifiable {
    let title: String?
    let fields: [RunSettingField]

    var id: String { title ?? "" }
}

enum RunSettingsSheet: Hashable, Identifiable {
    case topic(RunSettingTopic)
    case environment(String)
    case observations
    case wholeEnvironment
    case seeds
    case earlyStopping

    var id: Self { self }
}

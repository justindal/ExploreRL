import Foundation
import Gymnazo

extension RunSettingsViewModel {
    var networkParts: [NetworkPart] { NetworkPart.parts(of: config.algorithm) }

    var canEditNetwork: Bool { isEditable(.hyperparameter("netArch")) }

    var sharesLayers: Bool {
        get { !config.sac.useSeparateNetworks }
        set {
            guard canEditNetwork, newValue != sharesLayers else { return }
            edit { config in
                config.sac.useSeparateNetworks = !newValue
                if !newValue { config.sac.criticNetArch = config.sac.netArch }
            }
        }
    }

    func canChangeLayers(of part: NetworkPart) -> Bool {
        part == .actor || (config.algorithm == .sac && !sharesLayers)
    }

    func layers(of part: NetworkPart) -> [Int] { config.layers(of: part) }

    func setLayers(_ layers: [Int], of part: NetworkPart) {
        guard canEditNetwork, canChangeLayers(of: part), !layers.isEmpty else { return }
        edit { $0.setLayers(layers, of: part) }
    }

    func setLayerCount(_ count: Int, of part: NetworkPart) {
        let layers = layers(of: part)
        guard NetworkLayerSize.counts.contains(count) || count < layers.count else { return }
        let added = Array(repeating: layers.last ?? 64, count: max(0, count - layers.count))
        setLayers(Array(layers.prefix(count)) + added, of: part)
    }

    func setLayerSize(_ size: Int, at index: Int, of part: NetworkPart) {
        var layers = layers(of: part)
        guard layers.indices.contains(index) else { return }
        layers[index] = NetworkLayerSize.limited(Double(size))
        setLayers(layers, of: part)
    }

    func activationField(of part: NetworkPart) -> RunSettingField? {
        let field = RunSettingField.hyperparameter(
            part == .actor ? "activation" : "criticActivation")
        guard case .choice(let options)? = control(for: field)?.kind, options.count > 1 else {
            return nil
        }
        return field
    }

    var optimizerColumns: [OptimizerColumn] {
        let visible = Set(networkFields.map(\.settingID))
        return OptimizerColumn.all.filter { visible.contains($0.settingID(.beta1)) }
    }

    var extraNetworkFields: [RunSettingField] {
        let placed: Set<String> = [
            "netArch", "criticNetArch", "activation", "criticActivation", "useSeparateNetworks",
            "nCritics",
        ]
        let optimizer = Set(
            OptimizerColumn.all.flatMap { column in
                OptimizerColumn.Value.allCases.map(column.settingID)
            })
        return networkFields.filter { !placed.union(optimizer).contains($0.settingID) }
    }

    func networkShape(of part: NetworkPart) -> NetworkShape {
        let env = train.env(for: environmentID)
        let observed = env.flatMap { try? flatdim($0.observationSpace) }
        let moves = env.flatMap { try? flatdim($0.actionSpace) }
        let input: NetworkShape.End
        if let env, ObservationKind.hasImages(in: env.observationSpace) {
            input = .init(count: nil, singular: "image", plural: "image")
        } else {
            let total = part == .critics
                ? observed.flatMap { observed in moves.map { observed + $0 } } : observed
            input = .init(count: total, singular: "input", plural: "inputs")
        }
        let output: NetworkShape.End =
            part == .critics
            ? .init(count: 1, singular: "score", plural: "scores")
            : .init(count: moves, singular: "move", plural: "moves")
        return NetworkShape(input: input, layers: layers(of: part), output: output)
    }

    private var networkFields: [RunSettingField] {
        sections(for: .topic(.network)).flatMap(\.fields)
    }
}

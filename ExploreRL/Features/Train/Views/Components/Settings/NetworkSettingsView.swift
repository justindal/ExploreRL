import SwiftUI

struct NetworkSettingsView: View {
    @Bindable var viewModel: RunSettingsViewModel
    @State private var part = NetworkPart.actor
    @State private var showsAdvanced = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if !viewModel.networkParts.isEmpty {
                SettingSegments(
                    title: "Part of the network", options: viewModel.networkParts,
                    selection: part, name: \.title, onSelect: { part = $0 })
            }
            NetworkDiagram(shape: viewModel.networkShape(of: part))
                .padding(.bottom, 4)
            Group {
                if part == .critics {
                    critics
                }
                if viewModel.canChangeLayers(of: part) {
                    layers
                }
            }
            .disabled(!viewModel.canEditNetwork)
            .opacity(viewModel.canEditNetwork ? 1 : 0.5)
            if !viewModel.optimizerColumns.isEmpty || !viewModel.extraNetworkFields.isEmpty {
                advanced
            }
        }
    }

    private var critics: some View {
        SettingsRowGroup {
            SettingStepperRow(
                title: "Critics", value: criticCount,
                previous: criticCount > 1 ? criticCount - 1 : nil,
                next: criticCount < 4 ? criticCount + 1 : nil,
                onChange: { viewModel.setNumber(Double($0), for: .hyperparameter("nCritics")) })
            if viewModel.config.algorithm == .sac {
                SettingFlagRow(
                    title: "Same layers as the actor", detail: nil, isOn: $viewModel.sharesLayers)
            }
            activation
        }
        .runSettingsCard()
    }

    @ViewBuilder
    private var layers: some View {
        let sizes = viewModel.layers(of: part)
        SettingSegments(
            title: "Network size", options: NetworkPreset.allCases,
            selection: NetworkPreset(layers: sizes), name: \.title,
            onSelect: { viewModel.setLayers($0.layers, of: part) })
        SettingsRowGroup {
            SettingStepperRow(
                title: "Hidden layers", value: sizes.count,
                previous: sizes.count > NetworkLayerSize.counts.lowerBound ? sizes.count - 1 : nil,
                next: sizes.count < NetworkLayerSize.counts.upperBound ? sizes.count + 1 : nil,
                onChange: { viewModel.setLayerCount($0, of: part) })
            ForEach(sizes.indices, id: \.self) { index in
                SettingStepperRow(
                    title: "Layer \(index + 1)", value: sizes[index],
                    previous: NetworkLayerSize.previous(before: sizes[index]),
                    next: NetworkLayerSize.next(after: sizes[index]),
                    onChange: { viewModel.setLayerSize($0, at: index, of: part) },
                    onEntry: {
                        viewModel.setLayerSize(NetworkLayerSize.limited($0), at: index, of: part)
                    })
            }
            if part == .actor {
                activation
            }
        }
        .runSettingsCard()
    }

    @ViewBuilder
    private var activation: some View {
        if let field = viewModel.activationField(of: part),
            case .choice(let options)? = viewModel.control(for: field)?.kind
        {
            HStack(spacing: 12) {
                Text("Activation")
                    .foregroundStyle(AppColor.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                SettingSegments(
                    title: "Activation", options: options, selection: viewModel.text(for: field),
                    isCompact: true, name: RunSettingControl.optionTitle,
                    onSelect: { viewModel.setText($0, for: field) })
            }
            .padding(.vertical, 8)
            .frame(minHeight: 56)
        }
    }

    private var advanced: some View {
        SettingsRowGroup {
            Button { withAnimation(.snappy) { showsAdvanced.toggle() } } label: {
                HStack {
                    Text("Advanced")
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.app(.footnote).weight(.semibold))
                        .foregroundStyle(AppColor.secondaryInk)
                        .rotationEffect(.degrees(showsAdvanced ? 180 : 0))
                }
                .frame(minHeight: 52)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .foregroundStyle(AppColor.ink)
            .accessibilityValue(showsAdvanced ? "Open" : "Closed")
            if showsAdvanced {
                if !viewModel.optimizerColumns.isEmpty {
                    OptimizerTable(columns: viewModel.optimizerColumns, viewModel: viewModel)
                }
                ForEach(viewModel.extraNetworkFields) { field in
                    SettingControlRow(field: field, viewModel: viewModel)
                }
            }
        }
        .runSettingsCard()
    }

    private var criticCount: Int { Int(viewModel.number(for: .hyperparameter("nCritics"))) }
}

import SwiftUI

struct SettingControlRow: View {
    let field: RunSettingField
    @Bindable var viewModel: RunSettingsViewModel
    var showsDetail = true

    var body: some View {
        if let control = viewModel.control(for: field) {
            row(control)
                .disabled(!viewModel.isEditable(field))
                .opacity(viewModel.isEditable(field) ? 1 : 0.5)
        }
    }

    @ViewBuilder
    private func row(_ control: RunSettingControl) -> some View {
        let detail = showsDetail ? control.detail : nil
        switch control.kind {
        case .number(let format):
            SettingNumberRow(
                title: control.title, detail: detail, format: format,
                value: viewModel.number(for: field), isChanged: viewModel.isChanged(field),
                warning: viewModel.warning(for: field)
            ) { viewModel.setNumber($0, for: field) }
        case .toggle:
            SettingFlagRow(
                title: control.title, detail: detail, isOn: $viewModel[flag: field])
        case .choice(let options):
            SettingChoiceRow(
                title: control.title, detail: detail, options: options,
                isChanged: viewModel.isChanged(field),
                selection: $viewModel[text: field])
        case .text(let prompt):
            SettingTextRow(
                title: control.title, detail: detail, prompt: prompt,
                message: viewModel.message(for: field), text: $viewModel[text: field])
        }
    }
}

extension RunSettingsViewModel {
    subscript(flag field: RunSettingField) -> Bool {
        get { flag(for: field) }
        set { setFlag(newValue, for: field) }
    }

    subscript(text field: RunSettingField) -> String {
        get { text(for: field) }
        set { setText(newValue, for: field) }
    }
}

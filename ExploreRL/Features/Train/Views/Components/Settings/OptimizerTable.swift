import SwiftUI

struct OptimizerTable: View {
    let columns: [OptimizerColumn]
    let viewModel: RunSettingsViewModel

    var body: some View {
        Grid(horizontalSpacing: 8, verticalSpacing: 10) {
            GridRow {
                heading("Adam")
                    .gridColumnAlignment(.leading)
                if !isSingle {
                    ForEach(columns) { heading($0.title) }
                }
            }
            ForEach(OptimizerColumn.Value.allCases, id: \.self) { value in
                GridRow {
                    Text(value.title)
                        .foregroundStyle(AppColor.ink)
                        .frame(maxWidth: isSingle ? .infinity : nil, alignment: .leading)
                    ForEach(columns) { cell(value, in: $0) }
                }
            }
        }
        .padding(.vertical, 14)
    }

    private var isSingle: Bool { columns.count == 1 }

    private func heading(_ text: String) -> some View {
        Text(text)
            .font(.app(.footnote))
            .foregroundStyle(AppColor.secondaryInk)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }

    private func cell(_ value: OptimizerColumn.Value, in column: OptimizerColumn) -> some View {
        let field = RunSettingField.hyperparameter(column.settingID(value))
        let title = isSingle ? value.title : "\(column.title) \(value.title)"
        let isEditable = viewModel.isEditable(field)
        return SettingNumberField(
            title: title, value: viewModel.number(for: field), alignment: .center,
            showsAlternateText: true
        ) { viewModel.setNumber($0, for: field) }
        .font(.app(.subheadline))
        .fontWeight(viewModel.isChanged(field) ? .semibold : .regular)
        .foregroundStyle(viewModel.isChanged(field) ? AppColor.brand : AppColor.ink)
        .padding(.horizontal, 6)
        .frame(maxWidth: isSingle ? 146 : .infinity, minHeight: 38)
        .background(AppColor.ink.opacity(0.08), in: .rect(cornerRadius: 12, style: .continuous))
        .disabled(!isEditable)
        .opacity(isEditable ? 1 : 0.5)
    }
}

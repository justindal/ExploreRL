import SwiftUI

struct RunSettingSheetView: View {
    let sheet: RunSettingsSheet
    let viewModel: RunSettingsViewModel
    @State private var height = 420.0
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                if let curve = viewModel.curve(for: sheet) {
                    SettingCurveChart(curve: curve)
                }
                if sheet == .topic(.network) {
                    NetworkSettingsView(viewModel: viewModel)
                } else {
                    sections
                }
                if let title = viewModel.restoreTitle(for: sheet) {
                    Button(title) { viewModel.restore(sheet) }
                        .buttonStyle(.quietCapsuleAction)
                        .disabled(viewModel.changedFields(in: sheet).isEmpty)
                }
            }
            .padding(.horizontal, AppLayout.spacing)
            .padding(.top, 28)
            .padding(.bottom, AppLayout.spacing)
            .frame(minWidth: 0, maxWidth: .infinity)
            .onGeometryChange(for: Double.self) { $0.size.height } action: { height = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .background(AppColor.paper)
        .presentationBackground(AppColor.paper)
        .presentationDetents([.height(height)])
        .presentationSizing(.form.fitted(horizontal: false, vertical: true))
        .presentationDragIndicator(.visible)
        #if os(macOS)
            .frame(width: 440, height: min(640, height))
        #endif
    }

    private var sections: some View {
        ForEach(viewModel.sections(for: sheet)) { section in
            if let title = section.title {
                SettingsHeading(title: title)
                    .padding(.horizontal, 8)
                    .padding(.bottom, -8)
            }
            SettingsRowGroup {
                ForEach(section.fields) { field in
                    SettingControlRow(
                        field: field, viewModel: viewModel, showsDetail: showsDetails)
                }
            }
            .runSettingsCard()
        }
    }

    private var showsDetails: Bool {
        if case .environment = sheet { return false }
        return true
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(viewModel.title(for: sheet))
                    .font(.app(.title2).bold())
                    .foregroundStyle(AppColor.ink)
                    .accessibilityAddTraits(.isHeader)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.app(.footnote).weight(.bold))
                        .foregroundStyle(AppColor.ink)
                        .frame(width: 36, height: 36)
                        .background(AppColor.ink.opacity(0.08), in: .circle)
                        .frame(width: 44, height: 44)
                        .contentShape(.circle)
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.cancelAction)
                .accessibilityLabel("Close")
            }
            if let explanation = viewModel.explanation(for: sheet) {
                Text(explanation)
                    .foregroundStyle(AppColor.secondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let lockNote {
                Label(lockNote, systemImage: "lock.fill")
                    .font(.app(.footnote).weight(.medium))
                    .foregroundStyle(AppColor.secondaryInk)
                    .padding(.top, 4)
            }
        }
        .padding(.horizontal, 8)
    }

    private var lockNote: String? {
        let fields = viewModel.sections(for: sheet).flatMap(\.fields)
        let locked = fields.filter { !viewModel.isEditable($0) }
        if locked.isEmpty { return nil }
        if viewModel.isTraining { return "Pause training to change these" }
        return locked.count == fields.count
            ? "Fixed for this run" : "Faded settings are fixed for this run"
    }
}

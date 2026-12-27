import SwiftUI

struct RunSettingsView: View {
    let isSheet: Bool
    @State private var viewModel: RunSettingsViewModel
    @State private var confirmsReset = false
    @Environment(\.dismiss) private var dismiss

    init(environmentID: String, train: TrainViewModel, isSheet: Bool) {
        self.isSheet = isSheet
        _viewModel = State(
            initialValue: RunSettingsViewModel(environmentID: environmentID, train: train))
    }

    var body: some View {
        page
            .sheet(item: $viewModel.sheet) { sheet in
                RunSettingSheetView(sheet: sheet, viewModel: viewModel)
            }
            .sheet(isPresented: $viewModel.showsPresets) {
                RunPresetsSheet(run: viewModel)
            }
            .alert("Reset to defaults?", isPresented: $confirmsReset) {
                Button("Reset", role: .destructive, action: viewModel.resetToDefaults)
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Every run and environment setting goes back to its default.")
            }
            .alert("Could not apply settings", isPresented: showsError) {
            } message: {
                Text(viewModel.applyError ?? "")
            }
            .onChange(of: viewModel.train.trainingConfigs[viewModel.environmentID]) {
                viewModel.syncWithRun()
            }
            .onChange(of: viewModel.availableAlgorithms, initial: true) {
                viewModel.syncWithRun()
            }
            .onChange(of: viewModel.hasProgress) { _, hasProgress in
                if !hasProgress { viewModel.startOver() }
            }
            .onDisappear(perform: viewModel.close)
    }

    @ViewBuilder
    private var page: some View {
        if isSheet {
            NavigationStack {
                scroll
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Close", systemImage: "xmark") { dismiss() }
                                .tint(.primary)
                        }
                    }
            }
            #if os(macOS)
                .frame(minWidth: 460, idealWidth: 520, minHeight: 620)
            #endif
        } else {
            scroll
        }
    }

    private var scroll: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                RunSettingsHeader(viewModel: viewModel, showsTitle: isSheet)
                RunSettingsContent(viewModel: viewModel) { confirmsReset = true }
            }
            .padding(.horizontal, AppLayout.spacing)
            .padding(.bottom, AppLayout.sectionSpacing)
            .frame(maxWidth: 640)
            .frame(minWidth: 0, maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(AppColor.paper)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if viewModel.changeCount > 0 {
                RunSettingsApplyBar(viewModel: viewModel)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.snappy(duration: 0.25), value: viewModel.changeCount > 0)
    }

    private var showsError: Binding<Bool> {
        Binding(
            get: { viewModel.applyError != nil },
            set: { if !$0 { viewModel.applyError = nil } })
    }
}

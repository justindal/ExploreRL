import SwiftUI

struct SettingsPresentations: ViewModifier {
    @Bindable var viewModel: SettingsViewModel
    @Binding var sheet: SettingsSheet?
    @Binding var showsImporter: Bool
    @Binding var showsIntroduction: Bool
    let onIntroductionFinished: () -> Void
    @State private var showExportShare = false

    func body(content: Content) -> some View {
        content
            .sheet(item: $sheet) { sheet in
                Group {
                    switch sheet {
                    case .systemCheck: SystemCheckSheet(viewModel: viewModel)
                    case .questions: FAQSheet(viewModel: viewModel)
                    case .acknowledgements: AcknowledgementsSheet()
                    }
                }
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationContentInteraction(.scrolls)
            }
            #if os(iOS)
                .fullScreenCover(isPresented: $showsIntroduction) { introduction }
            #else
                .sheet(isPresented: $showsIntroduction) {
                    introduction.frame(minWidth: 900, minHeight: 700)
                }
            #endif
            .fileImporter(
                isPresented: $showsImporter,
                allowedContentTypes: [SessionStorage.archiveContentType],
                allowsMultipleSelection: true
            ) { result in
                switch result {
                case .success(let urls): viewModel.importSessions(from: urls)
                case .failure(let error): viewModel.transferError = error.localizedDescription
                }
            }
            .onChange(of: viewModel.exportURL) { _, url in
                guard let url else { return }
                #if os(macOS)
                    SessionSharePresenter.present(url: url)
                    viewModel.clearExportURL()
                #else
                    showExportShare = true
                #endif
            }
            #if os(iOS)
                .sheet(isPresented: $showExportShare, onDismiss: viewModel.clearExportURL) {
                    if let url = viewModel.exportURL {
                        ActivitySheet(url: url)
                    }
                }
            #endif
            .modifier(SettingsAlerts(viewModel: viewModel))
    }

    private var introduction: some View {
        OnboardingView(pages: OnboardingItem.pages) {
            onIntroductionFinished()
            showsIntroduction = false
        }
    }
}

private struct SettingsAlerts: ViewModifier {
    @Bindable var viewModel: SettingsViewModel

    func body(content: Content) -> some View {
        content
            .alert("Delete Failed", isPresented: isPresent($viewModel.deleteAllError)) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.deleteAllError ?? "")
            }
            .alert("Saved Agents Deleted", isPresented: isPresent($viewModel.deletedSessionsCount)) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Deleted ^[\(viewModel.deletedSessionsCount ?? 0) saved agent](inflect: true).")
            }
            .alert("Transfer Failed", isPresented: isPresent($viewModel.transferError)) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.transferError ?? "")
            }
            .alert("Import Complete", isPresented: isPresent($viewModel.lastImportedCount)) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Imported ^[\(viewModel.lastImportedCount ?? 0) agent](inflect: true).")
            }
            .alert("Export Failed", isPresented: isPresent($viewModel.exportError)) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.exportError ?? "")
            }
    }

    private func isPresent<Value: Sendable>(_ value: Binding<Value?>) -> Binding<Bool> {
        Binding(
            get: { value.wrappedValue != nil },
            set: { if !$0 { value.wrappedValue = nil } }
        )
    }
}

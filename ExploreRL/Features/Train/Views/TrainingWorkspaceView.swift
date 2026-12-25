import Gymnazo
import SwiftUI

struct TrainingWorkspaceView<StageMenu: View>: View {
    static var minimumWidth: CGFloat { 780 }

    let id: String
    let env: any Env
    @Bindable var vm: TrainViewModel
    @Binding var showsSettings: Bool
    let onOpenRun: (String) -> Void
    @ViewBuilder let menu: StageMenu
    @State private var width = 0.0

    var body: some View {
        HStack(spacing: 0) {
            TrainingWorkspaceStage(id: id, env: env, vm: vm, onOpenRun: onOpenRun) { menu }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            sidePanel
                .frame(width: min(400, max(320, width * 0.38)))
                .frame(maxHeight: .infinity)
                .background { AppColor.paper.ignoresSafeArea() }
        }
        .onGeometryChange(for: Double.self) { $0.size.width } action: { width = $0 }
        .task { vm.refreshSavedBestRewards() }
    }

    @ViewBuilder
    private var sidePanel: some View {
        if showsSettings {
            VStack(spacing: 0) {
                HStack {
                    Text("Run settings")
                        .font(.app(.title3).bold())
                        .foregroundStyle(AppColor.ink)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button("Done") { showsSettings = false }
                        .buttonStyle(.plain)
                        .font(.app(.body).weight(.semibold))
                        .foregroundStyle(AppColor.brand)
                        .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                        .contentShape(Rectangle())
                }
                .padding(.horizontal, 24)
                TrainSettingsView(envID: id, vm: vm, showsDismissButton: false)
                    .id(id)
                    .scrollContentBackground(.hidden)
            }
        } else {
            ScrollView {
                TrainingRunDetails(id: id, env: env, vm: vm) { showsSettings = true }
                    .padding(.vertical, 20)
            }
        }
    }
}

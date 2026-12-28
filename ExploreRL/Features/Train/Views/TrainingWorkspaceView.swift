import Gymnazo
import SwiftUI

struct TrainingWorkspaceView<StageMenu: View>: View {
    static var minimumWidth: CGFloat { 780 }

    static func sidePanelWidth(in width: Double) -> Double { min(400, max(320, width * 0.38)) }

    let id: String
    let env: any Env
    @Bindable var vm: TrainViewModel
    @Binding var showsSettings: Bool
    let onOpenRun: (String) -> Void
    let onEvaluate: () -> Void
    @ViewBuilder let menu: StageMenu
    @State private var width = 0.0

    var body: some View {
        HStack(spacing: 0) {
            TrainingWorkspaceStage(
                id: id, env: env, vm: vm, content: stageContent, onOpenRun: onOpenRun
            ) { menu }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            sidePanel
                .frame(width: Self.sidePanelWidth(in: width))
                .frame(maxHeight: .infinity)
                .background { AppColor.paper.ignoresSafeArea() }
                .outlined(edge: .leading)
        }
        .onGeometryChange(for: Double.self) { $0.size.width } action: { width = $0 }
        .task { await vm.refreshSavedAgents() }
    }

    private var stageContent: TrainingStageContent {
        vm.stageContent(for: id, besideSettings: showsSettings)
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
                RunSettingsView(environmentID: id, train: vm, isSheet: false)
                    .id(id)
            }
        } else {
            ScrollView {
                TrainingRunDetails(
                    id: id, env: env, vm: vm, showsCharts: stageContent == .picture,
                    onEditSettings: { showsSettings = true }, onEvaluate: onEvaluate
                )
                .padding(.vertical, 20)
            }
        }
    }
}

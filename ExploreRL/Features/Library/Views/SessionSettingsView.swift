import SwiftUI

struct SessionSettingsView: View {
    let session: SavedSession
    let state: TrainingState
    var showsCharts = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if showsCharts, state.hasHistory {
                    SessionFacts(session: session, state: state)
                        .surfacePanel()
                    TrainingChartsSection(state: state)
                }
                SessionSettingsPanels(session: session)
            }
            .padding()
        }
        .labeledContentStyle(AdaptiveLabeledContentStyle())
        .background(AppColor.paper)
        .navigationTitle(showsCharts ? "Charts and Settings" : "Run Settings")
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

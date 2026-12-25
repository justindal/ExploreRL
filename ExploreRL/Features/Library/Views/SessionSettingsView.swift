import SwiftUI

struct SessionSettingsView: View {
    let session: SavedSession
    var showsCharts = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if showsCharts, session.trainingState.hasHistory {
                    SessionFacts(session: session)
                        .surfacePanel()
                    TrainingChartsSection(state: session.trainingState)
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

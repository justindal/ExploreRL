import SwiftUI

struct SessionEvaluationSheet: View {
    let session: SavedSession
    let vm: EvaluateViewModel

    var body: some View {
        EvaluationSheetContainer {
            EvaluateDetailView(session: session, vm: vm)
        }
        .readsInterfaceStyle()
    }
}

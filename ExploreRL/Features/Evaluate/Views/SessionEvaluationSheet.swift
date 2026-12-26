import SwiftUI

struct SessionEvaluationSheet: View {
    let session: SavedSession
    @Bindable var vm: EvaluateViewModel

    var body: some View {
        NavigationStack {
            EvaluateDetailView(session: session, vm: vm)
        }
        .presentationSizing(.page)
        #if os(macOS)
            .frame(minWidth: 660, idealWidth: 900, minHeight: 500, idealHeight: 720)
        #endif
        .readsInterfaceStyle()
    }
}

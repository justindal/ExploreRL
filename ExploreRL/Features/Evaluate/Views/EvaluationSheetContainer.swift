import SwiftUI

struct EvaluationSheetContainer<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        NavigationStack { content }
            .environment(\.stageStylesStatusBar, false)
            #if os(iOS)
                .presentationSizing(.page)
            #else
                .frame(minWidth: 760, idealWidth: 1040, minHeight: 540, idealHeight: 700)
                .presentationSizing(.fitted)
            #endif
    }
}

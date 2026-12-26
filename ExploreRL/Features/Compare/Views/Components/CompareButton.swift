import SwiftUI

struct CompareButton: View {
    let action: () -> Void

    var body: some View {
        Button("Compare…", systemImage: "chart.xyaxis.line", action: action)
    }
}

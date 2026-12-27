import SwiftUI

struct BestBadge: View {
    var body: some View {
        Text("Best")
            .font(.app(.caption).weight(.semibold))
            .foregroundStyle(AppColor.improving)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(AppColor.improving.opacity(0.14), in: .capsule)
    }
}

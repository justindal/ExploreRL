import SwiftUI

struct HomeSettingsLink: View {
    let color: Color

    var body: some View {
        NavigationLink(value: HomeRoute.settings) {
            Label("Settings", systemImage: "gearshape")
                .labelStyle(.iconOnly)
                .foregroundStyle(color)
        }
        .tint(color)
    }
}

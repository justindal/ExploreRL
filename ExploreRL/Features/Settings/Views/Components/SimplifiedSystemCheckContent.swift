import SwiftUI

struct SimplifiedSystemCheckContent: View {
    let viewModel: SettingsViewModel
    let headline: SystemCheckHeadline

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(headline.title)
                        .font(.app(.title2).bold())
                        .foregroundStyle(AppColor.ink)
                    Text(headline.detail)
                        .font(.app(.subheadline))
                        .foregroundStyle(AppColor.secondaryInk)
                }
                .accessibilityElement(children: .combine)
                if check.speed != nil {
                    SystemCheckResults(check: check, showsArtwork: false)
                }
                if !viewModel.slowdowns.isEmpty {
                    SystemCheckSlowdowns(slowdowns: viewModel.slowdowns)
                }
                SystemCheckDetails(info: viewModel.deviceInfo, speed: check.speed)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(AppLayout.spacing)
        }
        .background(AppColor.paper)
        .navigationTitle("System Check")
    }

    private var check: SystemCheckViewModel { viewModel.systemCheck }
}

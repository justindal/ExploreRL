import SwiftUI

struct LibraryFilters: View {
    @Bindable var viewModel: LibraryViewModel
    let matchCount: Int
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        FittedSheet("Sort and filter") {
            RunSettingsGroup(title: "Sort by") {
                ForEach(SortOrder.allCases) { order in
                    ChoiceRow(title: order.rawValue, isSelected: order == viewModel.sortOrder) {
                        viewModel.sortOrder = order
                    }
                }
            }
            VStack(alignment: .leading, spacing: 14) {
                SettingsHeading(title: "Algorithms")
                    .padding(.horizontal, 8)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 8)], spacing: 8) {
                    ForEach(AlgorithmFilter.allCases) { filter in
                        ChoiceChip(
                            title: filter.rawValue,
                            isSelected: viewModel.algorithmFilters.contains(filter)
                        ) {
                            viewModel.algorithmFilters.formSymmetricDifference([filter])
                        }
                    }
                }
            }
            HStack(spacing: 10) {
                Button(resultTitle) { dismiss() }
                    .buttonStyle(.capsuleAction)
                    .disabled(matchCount == 0)
                Button("Reset", action: viewModel.resetFilters)
                    .buttonStyle(.quietCapsuleAction)
                    .fixedSize()
                    .disabled(!viewModel.hasCustomFilters)
            }
            .padding(.top, 4)
        }
    }

    private var resultTitle: String {
        switch matchCount {
        case 0: "No agents match"
        case 1: "Show 1 agent"
        default: "Show \(matchCount.formatted()) agents"
        }
    }
}

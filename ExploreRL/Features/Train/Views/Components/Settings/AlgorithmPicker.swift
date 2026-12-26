import SwiftUI

struct AlgorithmPicker: View {
    let algorithms: [AlgorithmType]
    let selection: AlgorithmType
    let onSelect: (AlgorithmType) -> Void
    @Environment(\.usesPosters) private var usesPosters
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: usesPosters ? 14 : 10) {
            SettingsHeading(title: "Algorithm")
                .padding(.horizontal, 8)
            if usesPosters {
                cards
            } else {
                segments
                    .padding(.horizontal, 8)
            }
        }
    }

    private var cards: some View {
        Grid(horizontalSpacing: 12, verticalSpacing: 12) {
            ForEach(rows, id: \.first) { row in
                GridRow {
                    ForEach(row) { algorithm in
                        AlgorithmCard(
                            algorithm: algorithm, isSelected: algorithm == selection
                        ) { onSelect(algorithm) }
                    }
                }
            }
        }
    }

    private var rows: [[AlgorithmType]] {
        let size = dynamicTypeSize.isAccessibilitySize ? 1 : 2
        return stride(from: 0, to: algorithms.count, by: size).map {
            Array(algorithms[$0..<min($0 + size, algorithms.count)])
        }
    }

    private var segments: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker("Algorithm", selection: Binding(get: { selection }, set: { onSelect($0) })) {
                ForEach(algorithms) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .controlSize(.large)
            Text(selection.summary)
                .font(.app(.footnote))
                .foregroundStyle(AppColor.secondaryInk)
        }
    }
}

private struct AlgorithmCard: View {
    let algorithm: AlgorithmType
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(algorithm.rawValue)
                        .font(.app(.headline))
                        .foregroundStyle(AppColor.ink)
                    Spacer(minLength: 4)
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.app(.title3))
                        .foregroundStyle(isSelected ? AppColor.brand : AppColor.secondaryInk)
                }
                Text(algorithm.summary)
                    .font(.app(.footnote))
                    .foregroundStyle(AppColor.secondaryInk)
                    .multilineTextAlignment(.leading)
            }
            .padding(18)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(AppColor.surface, in: shape)
            .overlay {
                if isSelected { shape.strokeBorder(AppColor.brand, lineWidth: 3) }
            }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

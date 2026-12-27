import SwiftUI

/// A step count to type or drag, on the environment's poster in Modern.
struct StepCountControl: View {
    let title: String
    let unit: String
    let caption: String?
    let steps: Int
    let position: Double
    let limits: (lower: String, upper: String)
    let poster: EnvironmentPoster
    var isLive = false
    let onEnter: (Double) -> Void
    let onMove: (Double) -> Void
    var onEditing: (Bool) -> Void = { _ in }
    var onDragging: (Bool) -> Void = { _ in }
    @Environment(\.usesPosters) private var usesPosters

    var body: some View {
        if usesPosters {
            card
        } else {
            plain
        }
    }

    private var card: some View {
        PosterCard(poster: poster) {
            Text(title)
                .opacity(0.8)
            field(alignment: .leading)
                .font(.app(.largeTitle).bold())
            Text(caption.map { "\(unit), \($0)" } ?? unit)
                .opacity(0.8)
                .monospacedDigit()
        } content: {
            VStack(spacing: 6) {
                slider
                limitLabels
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 18)
        }
    }

    private var plain: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Text(title)
                    .font(.app(.title3).bold())
                    .foregroundStyle(AppColor.ink)
                    .layoutPriority(1)
                    .accessibilityAddTraits(.isHeader)
                field(alignment: .trailing)
                    .foregroundStyle(AppColor.ink)
                Text(unit)
                    .foregroundStyle(AppColor.ink)
            }
            slider
            limitLabels
            if let caption {
                Text(caption.prefix(1).uppercased() + caption.dropFirst())
                    .font(.app(.footnote))
                    .foregroundStyle(AppColor.secondaryInk)
            }
        }
        .padding(.horizontal, 8)
    }

    private func field(alignment: TextAlignment) -> some View {
        SettingNumberField(
            title: title, value: Double(steps), alignment: alignment, isLive: isLive,
            onCommit: onEnter, onEditing: onEditing)
    }

    private var slider: some View {
        SettingSlider(
            title: title, valueText: "\(steps.formatted()) \(unit)", position: position,
            onMove: onMove, onEditing: onDragging)
    }

    private var limitLabels: some View {
        HStack {
            Text(limits.lower)
            Spacer()
            Text(limits.upper)
        }
        .font(.app(.footnote))
        .foregroundStyle(AppColor.secondaryInk)
        .monospacedDigit()
        .accessibilityHidden(true)
    }
}

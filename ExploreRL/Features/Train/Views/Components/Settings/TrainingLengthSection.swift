import SwiftUI

struct TrainingLengthSection: View {
    let viewModel: RunSettingsViewModel
    @State private var draggedScale: TrainingLengthScale?
    @Environment(\.usesPosters) private var usesPosters

    var body: some View {
        if usesPosters {
            card
        } else {
            plain
        }
    }

    private var card: some View {
        let poster = EnvironmentPoster(environmentID: viewModel.environmentID)
        return VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Training length")
                    .opacity(0.8)
                field(alignment: .leading)
                    .font(.app(.largeTitle).bold())
                    .foregroundStyle(poster.ink)
                Text(caption.map { "steps, \($0)" } ?? "steps")
                    .opacity(0.8)
                    .monospacedDigit()
            }
            .foregroundStyle(poster.ink)
            .padding(.horizontal, 22)
            .padding(.top, 20)
            .padding(.bottom, 56)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(alignment: .leading) { TrainingLengthArt(poster: poster) }
            .clipped()
            VStack(spacing: 6) {
                slider
                limits
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 18)
        }
        .background(AppColor.surface)
        .clipShape(.rect(cornerRadius: 26, style: .continuous))
    }

    private var plain: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Text("Training length")
                    .font(.app(.title3).bold())
                    .foregroundStyle(AppColor.ink)
                    .layoutPriority(1)
                    .accessibilityAddTraits(.isHeader)
                field(alignment: .trailing)
                    .foregroundStyle(AppColor.ink)
                Text("steps")
                    .foregroundStyle(AppColor.ink)
            }
            slider
            limits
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
            title: "Training length", value: Double(steps), alignment: alignment,
            onCommit: { viewModel.setTotalSteps(Int(min($0, 1e9).rounded())) },
            onEditing: { viewModel.isAdjusting = $0 })
    }

    private var slider: some View {
        SettingSlider(
            title: "Training length", valueText: "\(steps.formatted()) steps",
            position: scale.position(of: steps),
            onMove: { viewModel.setTotalSteps(scale.steps(at: $0)) },
            onEditing: { isEditing in
                draggedScale = isEditing ? scale : nil
                viewModel.isAdjusting = isEditing
            })
    }

    private var limits: some View {
        HStack {
            Text(viewModel.hasProgress
                ? "\(scale.lower.formatted()) trained" : scale.lower.formatted())
            Spacer()
            Text(scale.upper.formatted())
        }
        .font(.app(.footnote))
        .foregroundStyle(AppColor.secondaryInk)
        .monospacedDigit()
        .accessibilityHidden(true)
    }

    private var steps: Int { viewModel.config.totalTimesteps }

    private var scale: TrainingLengthScale {
        draggedScale ?? TrainingLengthScale(steps: steps, trained: viewModel.trainedSteps)
    }

    private var caption: String? {
        if viewModel.hasProgress {
            let left = max(0, steps - viewModel.trainedSteps)
            return left == 0 ? "all trained" : "\(left.formatted()) to go"
        }
        guard let duration = viewModel.config.shortestDuration(from: 0), duration >= 60 else {
            return nil
        }
        return usesPosters
            ? "at least \(duration.roughDuration)"
            : "at least \(duration.roughDuration) with live view on"
    }
}

private struct TrainingLengthArt: View {
    let poster: EnvironmentPoster

    var body: some View {
        GeometryReader { proxy in
            EnvironmentPosterArt(poster: poster)
                .frame(width: proxy.size.width * 1.5, height: proxy.size.height * 1.3)
                .offset(y: proxy.size.height * -0.3)
        }
        .overlay { textBackdrop }
    }

    private var textBackdrop: some View {
        poster.background
            .mask {
                LinearGradient(
                    stops: [.init(color: .black, location: 0.5), .init(color: .clear, location: 0.7)],
                    startPoint: .leading, endPoint: .trailing)
            }
            .mask {
                LinearGradient(
                    stops: [.init(color: .black, location: 0.62), .init(color: .clear, location: 0.72)],
                    startPoint: .top, endPoint: .bottom)
            }
    }
}

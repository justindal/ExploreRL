import Charts
import SwiftUI

struct HomeCloseCard: View {
    let agent: HomeCloseAgent
    let onTrain: () -> Void
    @Environment(\.environmentTitles) private var environmentTitles

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                EnvironmentPosterArt(poster: poster)
                    .frame(width: 48, height: 48)
                    .clipShape(.rect(cornerRadius: 13, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .strokeBorder(poster.ink.opacity(0.22), lineWidth: 1)
                    }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.app(.headline))
                    Text(agent.remainingText)
                        .font(.app(.subheadline))
                        .opacity(0.8)
                        .monospacedDigit()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(agent.percentText)
                    .font(.app(.title2).bold())
                    .monospacedDigit()
                    .accessibilityLabel("\(agent.percentText) of the way")
            }
            .accessibilityElement(children: .combine)
            chart
                .frame(height: 96)
            Button(action: onTrain) {
                Text("Keep Training")
                    .font(.app(.headline))
                    .foregroundStyle(Color(hex: 0x10182F))
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(.white, in: .capsule)
                    .contentShape(.capsule)
            }
            .buttonStyle(.plain)
        }
        .foregroundStyle(poster.ink)
        .padding(18)
        .background(poster.background, in: .rect(cornerRadius: 30, style: .continuous))
    }

    private var chart: some View {
        Chart {
            RuleMark(y: .value("Goal", agent.goal))
                .foregroundStyle(poster.ink.opacity(0.6))
                .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 5]))
                .annotation(position: .bottom, alignment: .leading, spacing: 4) {
                    Text("Solved at \(agent.goal.rewardText)")
                        .font(.app(.caption).weight(.medium))
                        .foregroundStyle(poster.ink.opacity(0.8))
                }
            ForEach(curve.average) { point in
                LineMark(x: .value("Step", point.step), y: .value("Average", point.value))
                    .foregroundStyle(poster.signal)
                    .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
            }
            if let last = curve.average.last {
                PointMark(x: .value("Step", last.step), y: .value("Average", last.value))
                    .foregroundStyle(poster.signal)
                    .symbolSize(90)
            }
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartXScale(domain: 0...Double(max(1, curve.average.last?.step ?? 1)) * 1.03)
        .chartYScale(domain: .automatic(includesZero: false))
        .accessibilityHidden(true)
    }

    private var title: String {
        environmentTitles[agent.session.environmentID] ?? agent.session.environmentID
    }

    private var curve: RewardCurve { agent.curve }

    private var poster: EnvironmentPoster {
        EnvironmentPoster(environmentID: agent.session.environmentID)
    }
}

struct HomeCloseRow: View {
    let agent: HomeCloseAgent
    let onTrain: () -> Void
    @Environment(\.environmentTitles) private var environmentTitles

    var body: some View {
        HStack(spacing: 14) {
            EnvironmentPosterArt(poster: EnvironmentPoster(environmentID: agent.session.environmentID))
                .frame(width: 60, height: 60)
                .clipShape(.rect(cornerRadius: 15, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.app(.headline))
                    .foregroundStyle(AppColor.ink)
                Text(agent.remainingText)
                    .font(.app(.subheadline))
                    .foregroundStyle(AppColor.secondaryInk)
                    .monospacedDigit()
                ProgressView(value: min(1, agent.fraction))
                    .tint(AppColor.brand)
                    .accessibilityLabel("Progress to solved")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: onTrain) {
                Text("Train")
                    .font(.app(.subheadline).weight(.semibold))
                    .foregroundStyle(AppColor.paper)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .background(AppColor.brand, in: .capsule)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Keep training \(title)")
        }
    }

    private var title: String {
        environmentTitles[agent.session.environmentID] ?? agent.session.environmentID
    }
}

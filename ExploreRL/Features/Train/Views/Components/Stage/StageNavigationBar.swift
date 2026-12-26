import SwiftUI

struct StageScrollState: Equatable {
    var bar: Double = 0
    var title: Double = 0
    var sheet: Double = 0

    init() {}

    init(offset: Double, headerHeight: Double, titleBottom: Double, pinsHeader: Bool = false) {
        let sheetReachesBar = pinsHeader ? headerHeight + 10 : headerHeight - 6
        let fade = pinsHeader ? 16.0 : 24
        sheet = headerHeight > 0 ? Self.progress(offset, from: sheetReachesBar, length: fade) : 0
        bar = pinsHeader ? sheet : Self.progress(offset, from: 28, length: 32)
        let titlePasses = pinsHeader ? headerHeight - titleBottom + 34 : titleBottom
        title = titleBottom > 0 ? Self.progress(offset, from: titlePasses - 24, length: 24) : 0
    }

    private static func progress(_ offset: Double, from start: Double, length: Double) -> Double {
        min(1, max(0, (offset - start) / length))
    }
}

struct StageNavigationTitle: View {
    let poster: EnvironmentPoster
    let title: String
    let activity: String
    let reward: Double?
    var isSolved = false
    let scroll: StageScrollState

    var body: some View {
        VStack(spacing: 1) {
            Text(title)
                .font(.headline)
            Text(subtitle)
                .font(.caption.weight(.medium))
                .monospacedDigit()
                .opacity(0.75)
                .contentTransition(.numericText())
        }
        .lineLimit(1)
        .foregroundStyle(isOverSheet ? AppColor.ink : poster.ink)
        .animation(.smooth(duration: 0.25), value: isOverSheet)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .opacity(scroll.title)
        .offset(y: (1 - scroll.title) * 14)
        .accessibilityElement(children: .combine)
    }

    private var subtitle: String {
        guard isOverSheet, let reward else {
            return activity
        }
        return "\(isSolved ? "Solved, average" : "Average") \(reward.rewardText)"
    }

    private var isOverSheet: Bool { scroll.sheet > 0.5 }
}

struct StageNavigationText: View {
    let poster: EnvironmentPoster
    let title: String
    let scroll: StageScrollState

    var body: some View {
        Text(title)
            .font(.app(.headline))
            .foregroundStyle(scroll.sheet > 0.5 ? AppColor.ink : poster.ink)
            .lineLimit(1)
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .opacity(scroll.title)
    }
}

struct StageNavigationBackground: View {
    let color: Color
    let progress: Double
    let scroll: StageScrollState

    var body: some View {
        Color.clear
            .frame(height: 6)
            .frame(maxWidth: .infinity)
            .background {
                ZStack {
                    color
                    AppColor.paper.opacity(scroll.sheet)
                }
                .ignoresSafeArea(edges: .top)
            }
            .overlay(alignment: .bottom) { progressLine }
            .opacity(scroll.bar)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var progressLine: some View {
        Rectangle()
            .fill(AppColor.ink.opacity(0.1))
            .overlay {
                Rectangle()
                    .fill(AppColor.brand)
                    .scaleEffect(x: min(1, max(0, progress)), anchor: .leading)
            }
            .frame(height: 2)
            .opacity(scroll.sheet)
    }
}

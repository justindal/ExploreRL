import SwiftUI

struct AnimatedChartScale<Content: View>: View, Animatable {
    private var lowerX: Double
    private var upperX: Double
    private var lowerY: Double
    private var upperY: Double
    private let points: [RewardCurve.Point]
    private let goal: Double?
    private let content: (ClosedRange<Double>, ClosedRange<Double>) -> Content

    init(
        x: ClosedRange<Double>,
        y: ClosedRange<Double>,
        containing points: [RewardCurve.Point],
        goal: Double?,
        @ViewBuilder content: @escaping (ClosedRange<Double>, ClosedRange<Double>) -> Content
    ) {
        lowerX = x.lowerBound
        upperX = x.upperBound
        lowerY = y.lowerBound
        upperY = y.upperBound
        self.points = points
        self.goal = goal
        self.content = content
    }

    nonisolated var animatableData:
        AnimatablePair<AnimatablePair<Double, Double>, AnimatablePair<Double, Double>>
    {
        get { AnimatablePair(AnimatablePair(lowerX, upperX), AnimatablePair(lowerY, upperY)) }
        set {
            lowerX = newValue.first.first
            upperX = newValue.first.second
            lowerY = newValue.second.first
            upperY = newValue.second.second
        }
    }

    var body: some View {
        content(
            ChartScale.range(from: lowerX, to: upperX, containing: points.map { Double($0.step) }),
            ChartScale.range(
                from: lowerY, to: upperY,
                containing: points.map(\.value) + [goal].compactMap(\.self))
        )
        .transaction(value: points) { $0.animation = nil }
    }
}

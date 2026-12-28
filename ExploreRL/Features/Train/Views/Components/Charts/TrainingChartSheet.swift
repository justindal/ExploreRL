import SwiftUI

struct TrainingChartSheet: View {
    let state: TrainingState
    let metrics: [ChartMetric]
    @State var selected: ChartMetric
    @State private var lockYScale = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let points = selected.points(in: state)
        let values = points.map(\.value)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    MetricPicker(metrics: metrics, selected: $selected)
                    VStack(alignment: .leading, spacing: 20) {
                        Text(selected.explanation)
                            .font(.app(.subheadline))
                            .foregroundStyle(AppColor.secondaryInk)
                            .fixedSize(horizontal: false, vertical: true)
                        TrainingChart(
                            data: points, color: AppColor.brand, label: selected.title,
                            showAverage: selected.showsAverage, scaleMode: selected.scaleMode,
                            lockYScale: lockYScale
                        )
                        .id(selected)
                        .frame(height: 300)
                        if selected.showsAverage {
                            Text("The bold line is the average. The faint line shows single results.")
                                .font(.app(.caption))
                                .foregroundStyle(AppColor.secondaryInk)
                        }
                        VStack(spacing: 14) {
                            row("Latest", values.last)
                            Divider()
                            row("Highest", values.max())
                            Divider()
                            row("Lowest", values.min())
                            Divider()
                            Toggle("Keep the scale fixed", isOn: $lockYScale)
                                .tint(AppColor.brand)
                        }
                        .font(.app(.body))
                        .foregroundStyle(AppColor.ink)
                        .surfacePanel()
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.vertical, 12)
            }
            .background(AppColor.paper)
            .navigationTitle(selected.title)
            #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .onChange(of: selected) { lockYScale = false }
        .presentationDragIndicator(.visible)
        #if os(macOS)
            .frame(width: 560, height: 640)
        #endif
    }

    private func row(_ title: String, _ value: Double?) -> some View {
        LabeledContent(title) {
            Text(value.map(ChartMetric.formatted) ?? "—").monospacedDigit()
        }
    }
}

private struct MetricPicker: View {
    let metrics: [ChartMetric]
    @Binding var selected: ChartMetric

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(metrics) { metric in
                        chip(metric).id(metric)
                    }
                }
            }
            .contentMargins(.horizontal, 20, for: .scrollContent)
            .scrollIndicators(.hidden)
            .onAppear { proxy.scrollTo(selected, anchor: .center) }
        }
    }

    private func chip(_ metric: ChartMetric) -> some View {
        let isSelected = metric == selected
        return Button(metric.title) { selected = metric }
            .buttonStyle(.plain)
            .font(.app(.subheadline).weight(.medium))
            .foregroundStyle(isSelected ? AppColor.paper : AppColor.ink)
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .background(isSelected ? AppColor.ink : AppColor.surface, in: .capsule)
            .outlined(in: .capsule)
            .contentShape(.capsule)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

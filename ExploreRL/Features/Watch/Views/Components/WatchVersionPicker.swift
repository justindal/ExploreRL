import SwiftUI

/// A slider over the training run that picks what the panel in the middle shows.
struct WatchVersionPicker: View {
    let versions: [WatchVersion]
    let shown: [WatchVersion]
    let onChoose: (WatchVersion) -> Void
    @Environment(\.playPalette) private var palette
    @State private var dragged: Double?

    var body: some View {
        VStack(spacing: 6) {
            GeometryReader { proxy in
                let width = proxy.size.width
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(palette.ink.opacity(0.18))
                        .frame(height: 6)
                    ForEach(Array(versions.enumerated()), id: \.element.id) { index, version in
                        Circle()
                            .fill(palette.ink.opacity(shown.contains(version) ? 1 : 0.4))
                            .frame(width: 12, height: 12)
                            .offset(x: x(of: index, in: width) - 6)
                    }
                    knob
                        .offset(x: (dragged ?? x(of: selection, in: width)) - 16)
                }
                .frame(maxHeight: .infinity)
                .contentShape(.rect)
                .gesture(drag(in: width))
            }
            .frame(height: 36)
            HStack(spacing: 0) {
                ForEach(versions) { version in
                    Text(version.shortTitle)
                        .font(.app(.caption).weight(shown.contains(version) ? .bold : .medium))
                        .foregroundStyle(shown.contains(version) ? palette.ink : palette.secondaryInk)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .animation(.snappy(duration: 0.25), value: selection)
        .sensoryFeedback(.selection, trigger: selection)
        .accessibilityElement()
        .accessibilityLabel("Version in the middle")
        .accessibilityValue(versions[selection].title)
        .accessibilityAdjustableAction { direction in
            choose(selection + (direction == .increment ? 1 : -1))
        }
    }

    private var knob: some View {
        Circle()
            .fill(palette.ink)
            .frame(width: 32, height: 32)
            .overlay { Circle().fill(palette.background).frame(width: 12, height: 12) }
            .shadow(color: .black.opacity(0.25), radius: 6, y: 3)
    }

    private var selection: Int {
        shown.dropFirst().first.flatMap(versions.firstIndex(of:)) ?? 1
    }

    private func x(of index: Int, in width: Double) -> Double {
        width * (Double(index) + 0.5) / Double(versions.count)
    }

    private func drag(in width: Double) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let range = x(of: 1, in: width)...x(of: versions.count - 2, in: width)
                dragged = min(max(value.location.x, range.lowerBound), range.upperBound)
            }
            .onEnded { value in
                let index = Int(value.location.x / width * Double(versions.count))
                withAnimation(.snappy(duration: 0.25)) {
                    dragged = nil
                    choose(index)
                }
            }
    }

    private func choose(_ index: Int) {
        onChoose(versions[min(max(index, 1), versions.count - 2)])
    }
}

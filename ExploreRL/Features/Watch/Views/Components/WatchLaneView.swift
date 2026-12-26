import SwiftUI

struct WatchLaneView<Picture: View>: View {
    let lane: WatchLane
    let ratio: Double
    @ViewBuilder let picture: (WatchFrame) -> Picture
    @Environment(\.playPalette) private var palette
    @ScaledMetric(relativeTo: .headline) private var labelHeight = 44.0

    var body: some View {
        GeometryReader { proxy in
            let plan = WatchLanePlan(size: proxy.size, ratio: ratio, labelHeight: labelHeight)
            Group {
                if plan.isLabelBeside {
                    HStack(spacing: WatchLanePlan.spacing) {
                        board(plan.picture)
                        WatchLaneLabel(lane: lane, isRow: false)
                            .frame(maxWidth: 170, alignment: .leading)
                    }
                } else {
                    VStack(spacing: WatchLanePlan.labelSpacing) {
                        WatchLaneLabel(lane: lane, isRow: true)
                            .frame(width: plan.picture.width, height: labelHeight)
                        board(plan.picture)
                    }
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(lane.version.title), \(lane.version.stepText)")
        .accessibilityValue(accessibilityValue)
    }

    private func board(_ size: CGSize) -> some View {
        ZStack {
            palette.ink.opacity(0.1)
            if let frame = lane.frame {
                picture(frame)
            } else if lane.failure == nil {
                ProgressView()
                    .tint(palette.ink)
            }
            Color.black.opacity(lane.isDone && lane.frame != nil ? 0.3 : 0)
        }
        .frame(width: size.width, height: size.height)
        .clipShape(shape(size))
        .overlay { shape(size).strokeBorder(palette.ink.opacity(0.22), lineWidth: 1.5) }
        .overlay { message }
        .background {
            shape(size)
                .fill(palette.background)
                .shadow(color: .black.opacity(0.18), radius: 10, y: 5)
        }
        .animation(.smooth(duration: 0.25), value: lane.isDone)
    }

    @ViewBuilder
    private var message: some View {
        if let text = lane.message {
            Text(text)
                .font(.app(.footnote).weight(.semibold))
                .multilineTextAlignment(.center)
                .foregroundStyle(Color(hex: 0x10182F))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(.white, in: .rect(cornerRadius: 16, style: .continuous))
                .shadow(color: .black.opacity(0.2), radius: 10, y: 4)
                .padding(8)
                .minimumScaleFactor(0.7)
                .transition(.scale(scale: 0.9).combined(with: .opacity))
        }
    }

    private func shape(_ size: CGSize) -> RoundedRectangle {
        RoundedRectangle(cornerRadius: min(22, size.height * 0.12), style: .continuous)
    }

    private var accessibilityValue: String {
        [lane.frame.map { "Score \($0.score.rewardText)" }, lane.message]
            .compactMap(\.self).joined(separator: ", ")
    }
}

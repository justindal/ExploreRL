import SwiftUI

struct InterfaceStylePicker: View {
    @Binding var selection: InterfaceStyle

    var body: some View {
        HStack(spacing: 32) {
            ForEach(InterfaceStyle.allCases) { style in
                Button { selection = style } label: { option(style) }
                    .buttonStyle(.plain)
                    .accessibilityLabel(style.title)
                    .accessibilityAddTraits(selection == style ? .isSelected : [])
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    private func option(_ style: InterfaceStyle) -> some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        return VStack(spacing: 10) {
            preview(style)
                .padding(8)
                .frame(width: 104, height: 176, alignment: .top)
                .background(AppColor.paper)
                .clipShape(shape)
                .overlay {
                    shape.strokeBorder(
                        selection == style ? AppColor.brand : AppColor.ink.opacity(0.15),
                        lineWidth: selection == style ? 3 : 1
                    )
                }
            Text(style.title)
                .font(.app(.subheadline).weight(.medium))
            Image(systemName: selection == style ? "checkmark.circle.fill" : "circle")
                .font(.app(.title3))
                .foregroundStyle(selection == style ? AppColor.brand : .secondary)
        }
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func preview(_ style: InterfaceStyle) -> some View {
        switch style {
        case .posters:
            VStack(spacing: 5) {
                art(.lunarLander, radius: 9).frame(height: 62)
                ForEach([[EnvironmentPoster.cartPole, .carRacing], [.frozenLake, .mountainCar]], id: \.self) { row in
                    HStack(spacing: 5) {
                        ForEach(row, id: \.self) { art($0, radius: 7).frame(height: 44) }
                    }
                }
            }
        case .simplified:
            VStack(alignment: .leading, spacing: 8) {
                ForEach([EnvironmentPoster.lunarLander, .cartPole, .carRacing, .frozenLake, .mountainCar], id: \.self) { poster in
                    HStack(spacing: 6) {
                        art(poster, radius: 6).frame(width: 25, height: 25)
                        VStack(alignment: .leading, spacing: 4) {
                            Capsule().fill(AppColor.ink).frame(width: 34, height: 4)
                            Capsule().fill(AppColor.secondaryInk.opacity(0.5)).frame(width: 46, height: 3)
                        }
                    }
                }
            }
        }
    }

    private func art(_ poster: EnvironmentPoster, radius: CGFloat) -> some View {
        EnvironmentPosterArt(poster: poster)
            .outlinedClip(in: .rect(cornerRadius: radius, style: .continuous))
    }
}

#Preview {
    @Previewable @State var style = InterfaceStyle.posters
    InterfaceStylePicker(selection: $style)
}

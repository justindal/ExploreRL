import SwiftUI

struct SettingSegments<Value: Hashable>: View {
    let title: String
    let options: [Value]
    let selection: Value?
    var isCompact = false
    let name: (Value) -> String
    let onSelect: (Value) -> Void
    @Namespace private var namespace
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.self) { option in
                Button { onSelect(option) } label: {
                    Text(name(option))
                        .font(.app(.subheadline).bold())
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .foregroundStyle(option == selection && isEnabled ? AppColor.paper : AppColor.ink)
                        .padding(.horizontal, isCompact ? 16 : 4)
                        .frame(maxWidth: isCompact ? nil : .infinity, minHeight: isCompact ? 34 : 38)
                        .background {
                            if option == selection {
                                Capsule()
                                    .fill(isEnabled ? AppColor.brand : AppColor.ink.opacity(0.2))
                                    .matchedGeometryEffect(id: "selection", in: namespace)
                            }
                        }
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(option == selection ? .isSelected : [])
            }
        }
        .padding(3)
        .background(AppColor.ink.opacity(0.08), in: .capsule)
        .animation(.snappy(duration: 0.2), value: selection)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
    }
}

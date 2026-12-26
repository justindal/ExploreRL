import SwiftUI

struct PlaySetup: View {
    let vm: PlayViewModel
    @Environment(\.playPalette) private var palette
    @Namespace private var namespace

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 14) {
                opponent
                if vm.game.usesTimer { speeds.frame(width: 280) }
            }
            .frame(minWidth: 620)
            VStack(spacing: 12) {
                opponent
                if vm.game.usesTimer { speeds }
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    @ViewBuilder
    private var opponent: some View {
        if vm.opponents.isEmpty {
            Text("Save a \(vm.game.title) agent and you can race it here.")
                .font(.app(.subheadline).weight(.medium))
                .foregroundStyle(palette.secondaryInk)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 44)
        } else {
            Menu {
                Picker("Opponent", selection: selection) {
                    ForEach(vm.opponents) { session in
                        Text(label(for: session)).tag(session.id as UUID?)
                    }
                    Text("Nobody, just play").tag(nil as UUID?)
                }
                .pickerStyle(.inline)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: vm.opponent == nil ? "person.fill" : "flag.checkered")
                    Text(vm.opponent.map { "Racing \($0.name)" } ?? "Playing alone")
                        .lineLimit(1)
                    Image(systemName: "chevron.up.chevron.down")
                        .imageScale(.small)
                        .opacity(0.7)
                }
                .font(.app(.subheadline).weight(.semibold))
                .foregroundStyle(palette.ink)
                .padding(.horizontal, 18)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(palette.fill, in: .capsule)
                .contentShape(.capsule)
            }
            .buttonStyle(.plain)
            .menuIndicator(.hidden)
        }
    }

    private func label(for session: SavedSession) -> String {
        session.origin == .autosaved ? "\(session.name), recent run" : session.name
    }

    private var selection: Binding<UUID?> {
        Binding(
            get: { vm.opponent?.id },
            set: { id in
                Task { await vm.choose(vm.opponents.first { $0.id == id }) }
            })
    }

    private var speeds: some View {
        HStack(spacing: 0) {
            ForEach(PlaySpeed.allCases, id: \.self) { speed in
                Button { vm.choose(speed) } label: {
                    Text(speed.title)
                        .font(.app(.subheadline).weight(.semibold))
                        .foregroundStyle(speed == vm.speed ? palette.background : palette.ink)
                        .frame(maxWidth: .infinity, minHeight: 38)
                        .background {
                            if speed == vm.speed {
                                Capsule().fill(palette.ink)
                                    .matchedGeometryEffect(id: "speed", in: namespace)
                            }
                        }
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(speed == vm.speed ? .isSelected : [])
            }
        }
        .padding(3)
        .background(palette.fill, in: .capsule)
        .animation(.snappy(duration: 0.2), value: vm.speed)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Speed")
    }
}

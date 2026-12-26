import SwiftUI

extension EnvironmentValues {
    @Entry var runBarHeight: CGFloat = 0
}

private struct CurrentRunBarModifier: ViewModifier {
    @Bindable var vm: TrainViewModel
    let isEnabled: Bool
    let onOpen: (String) -> Void
    @State private var height: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .environment(\.runBarHeight, visibleRunID == nil ? 0 : height)
            .overlay(alignment: .bottom) {
                ZStack {
                    if let id = visibleRunID {
                        CurrentRunBar(id: id, vm: vm) { onOpen(id) }
                            .padding(.horizontal, AppLayout.spacing)
                            .padding(.vertical, AppLayout.compactSpacing)
                            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
                            .transition(.opacity)
                    }
                }
                .animation(.smooth(duration: 0.25), value: visibleRunID)
            }
    }

    private var visibleRunID: String? { isEnabled ? vm.unfinishedRunID : nil }
}

private struct RunBarInsetModifier: ViewModifier {
    @Environment(\.runBarHeight) private var height

    func body(content: Content) -> some View {
        content.safeAreaInset(edge: .bottom, spacing: 0) {
            Color.clear
                .frame(height: height)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

extension View {
    func currentRunBar(
        vm: TrainViewModel, isEnabled: Bool = true, onOpen: @escaping (String) -> Void
    ) -> some View {
        modifier(CurrentRunBarModifier(vm: vm, isEnabled: isEnabled, onOpen: onOpen))
    }

    func runBarInset() -> some View {
        modifier(RunBarInsetModifier())
    }
}

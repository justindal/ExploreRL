import SwiftUI

extension AnyTransition {
    static var heldUntilCovered: AnyTransition {
        .modifier(active: HeldModifier(presence: 0), identity: HeldModifier(presence: 1))
    }
}

private struct HeldModifier: ViewModifier, Animatable {
    var presence: Double

    var animatableData: Double {
        get { presence }
        set { presence = newValue }
    }

    func body(content: Content) -> some View {
        content.opacity(presence > 0.01 ? 1 : 0)
    }
}

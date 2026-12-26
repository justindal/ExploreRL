import SwiftUI

struct SessionPrimaryActions: View {
    var canTrain = true
    let onLoad: () -> Void
    let onEvaluate: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: 12) {
                    loadButton
                    evaluateButton
                }
            } else {
                HStack(spacing: 10) {
                    loadButton
                    evaluateButton
                        .frame(maxWidth: 148)
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var loadButton: some View {
        Button("Keep Training", systemImage: "play.fill", action: onLoad)
            .buttonStyle(.capsuleAction)
            .disabled(!canTrain)
    }

    private var evaluateButton: some View {
        Button("Evaluate", action: onEvaluate)
            .buttonStyle(.quietCapsuleAction)
    }
}

#Preview("Narrow actions", traits: .sizeThatFitsLayout) {
    SessionPrimaryActions(onLoad: {}, onEvaluate: {})
        .padding()
        .frame(width: 370)
}

#Preview("Large text", traits: .sizeThatFitsLayout) {
    SessionPrimaryActions(onLoad: {}, onEvaluate: {})
        .padding()
        .frame(width: 370)
        .dynamicTypeSize(.accessibility2)
}

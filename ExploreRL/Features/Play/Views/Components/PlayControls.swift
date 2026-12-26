import SwiftUI

struct PlayTouchSurface: View {
    let game: PlayGame
    let onPress: (PlayInput) -> Void
    @State private var anchor: CGPoint?
    @State private var hasMoved = false

    var body: some View {
        Color.clear
            .contentShape(.rect)
            .gesture(gesture)
            .accessibilityElement()
            .accessibilityLabel("Game controls")
            .accessibilityAddTraits(.allowsDirectInteraction)
            .accessibilityActions {
                if game == .flappyBird {
                    Button("Flap") { onPress(.tap) }
                } else {
                    ForEach(PlayDirection.allCases, id: \.self) { direction in
                        Button(direction.title) { onPress(.move(direction)) }
                    }
                }
            }
    }

    private var gesture: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .global)
            .onChanged { value in
                guard let anchor else {
                    self.anchor = value.startLocation
                    if game == .flappyBird { onPress(.tap) }
                    return
                }
                guard game != .flappyBird, !(game == .twentyFortyEight && hasMoved) else { return }
                let translation = CGSize(
                    width: value.location.x - anchor.x, height: value.location.y - anchor.y)
                guard let direction = PlayDirection(swipe: translation, minimum: 18) else { return }
                self.anchor = value.location
                hasMoved = true
                onPress(.move(direction))
            }
            .onEnded { _ in
                if !hasMoved, game != .flappyBird { onPress(.tap) }
                anchor = nil
                hasMoved = false
            }
    }
}

extension View {
    func playKeyboard(_ onPress: @escaping (PlayInput) -> Void) -> some View {
        onKeyPress(phases: .down) { press in
            switch press.key {
            case .space: onPress(.tap)
            case .upArrow, "w": onPress(.move(.up))
            case .rightArrow, "d": onPress(.move(.right))
            case .downArrow, "s": onPress(.move(.down))
            case .leftArrow, "a": onPress(.move(.left))
            default: return .ignored
            }
            return .handled
        }
    }
}

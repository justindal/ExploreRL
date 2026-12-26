import Gymnazo
import MLX

enum ObservationKind {
    static func hasImages(in space: any Space) -> Bool {
        if let box = boxSpace(from: space) {
            return box.dtype == .uint8 && box.shape?.count == 3
        }
        if let anySpace = space as? AnySpace { return hasImages(in: anySpace.base) }
        if let dict = space as? Dict { return dict.spaces.values.contains { hasImages(in: $0) } }
        if let tuple = space as? Tuple { return tuple.spaces.contains { hasImages(in: $0) } }
        return false
    }
}

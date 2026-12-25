import SwiftUI

extension Font {
    static func app(_ style: TextStyle) -> Font {
        #if os(macOS)
            switch style {
            case .largeTitle: .system(size: 32)
            case .title: .system(size: 26)
            case .title2: .system(size: 21)
            case .title3: .system(size: 17)
            case .headline: .system(size: 15, weight: .semibold)
            case .body: .system(size: 14)
            case .callout, .subheadline: .system(size: 13)
            case .footnote: .system(size: 12)
            case .caption: .system(size: 11.5)
            default: .system(style)
            }
        #else
            .system(style)
        #endif
    }
}

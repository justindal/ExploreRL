import SwiftUI

enum AppColor {
    static let paper = Color("Paper")
    static let surface = Color("Surface")
    static let outline = Color("Outline")
    static let prominentFill = Color("ProminentFill")
    static let ink = Color("Ink")
    static let secondaryInk = Color("SecondaryInk")
    static let brand = Color("Brand")
    static let secondLine = Color("SecondLine")
    static let runBar = Color("RunBar")
    static let improving = Color("Improving")
    static let declining = Color("Declining")
    static let signal = Color(hex: 0xFFD84D)
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

import SwiftUI

struct ChipArt: View {
    var showsTraces = true

    var body: some View {
        Canvas { context, _ in
            let pen = PosterPen(context: context)
            for (index, y) in [48.0, 62, 76, 90].enumerated() {
                if showsTraces {
                    pen.line([(91, y), (104, y), (130, y + Double(index) * 9)], 0x5E6BB8, width: 1.5)
                }
                pen.rect(8, y - 2.5, 12, 5, 0xD9D3FA, radius: 2)
                pen.rect(85, y - 2.5, 12, 5, 0xD9D3FA, radius: 2)
            }
            for x in [32.0, 46, 60, 74] {
                pen.rect(x - 2.5, 22, 5, 12, 0xD9D3FA, radius: 2)
                pen.rect(x - 2.5, 104, 5, 12, 0xD9D3FA, radius: 2)
            }
            context.fill(
                Path(
                    roundedRect: CGRect(x: 18, y: 32, width: 70, height: 74), cornerRadius: 14,
                    style: .continuous),
                with: .linearGradient(
                    Gradient(colors: [Color(hex: 0xE9E4FF), Color(hex: 0xA99CEB)]),
                    startPoint: CGPoint(x: 53, y: 32), endPoint: CGPoint(x: 53, y: 106)))
            pen.rect(33, 49, 40, 40, 0x1A2450, radius: 9)
            pen.dot(53, 69, 8, 0xFFD84D)
        }
        .accessibilityHidden(true)
    }
}

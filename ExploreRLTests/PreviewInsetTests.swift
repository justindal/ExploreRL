import CoreGraphics
import SwiftUI
import Testing
@testable import ExploreRL

@MainActor
struct PreviewInsetTests {
    @Test
    func testPreviewInset_whenSet_extendsTheEdgesOfThePicture() throws {
        #expect(try color(inset: 24, x: 4) == [255, 0, 0])
        #expect(try color(inset: 24, x: 196) == [0, 0, 255])
    }

    @Test
    func testPreviewInset_whenSet_shrinksThePicture() throws {
        #expect(try height(inset: 0) == 100)
        #expect(try height(inset: 24) == 76)
    }

    private func height(inset: CGFloat) throws -> Int {
        try #require(render(inset: inset)).height
    }

    private func color(inset: CGFloat, x: Int) throws -> [UInt8] {
        let image = try #require(render(inset: inset))
        var pixels = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let context = try #require(
            CGContext(
                data: &pixels, width: image.width, height: image.height, bitsPerComponent: 8,
                bytesPerRow: image.width * 4, space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        let index = (image.height / 2 * image.width + x) * 4
        return Array(pixels[index..<index + 3])
    }

    private func render(inset: CGFloat) -> CGImage? {
        let renderer = ImageRenderer(
            content: FixedSizeEnvWrapper(baseSize: CGSize(width: 200, height: 100)) {
                HStack(spacing: 0) {
                    Color(.sRGB, red: 1, green: 0, blue: 0)
                    Color(.sRGB, red: 0, green: 0, blue: 1)
                }
            }
            .environment(\.previewTopBleed, 0)
            .environment(\.previewInset, inset)
            .frame(width: 200)
        )
        renderer.scale = 1
        return renderer.cgImage
    }
}

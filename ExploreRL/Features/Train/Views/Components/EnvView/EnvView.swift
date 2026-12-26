//
//  EnvView.swift
//  ExploreRL
//
//  Created by Justin Daludado on 2026-02-04.
//

import Gymnazo
import SwiftUI

struct EnvView: View {
    let env: any Env
    let snapshot: (any Sendable)?
    var renderVersion: Int = 0
    @State private var output: RenderOutput?

    var body: some View {
        Group {
            if let displayedOutput {
                switch displayedOutput {
                case .ansi(let text):
                    ansiView(text)

                case .other(let snapshot):
                    EnvSnapshotView(snapshot: snapshot)

                case .collection:
                    unavailableView(title: "No Frames Available")

                case .depthArray:
                    unavailableView(title: "No Preview Available")

                #if canImport(CoreGraphics)
                    case .rgbArray(let image):
                        cgImageView(image)

                    case .statePixels(let image):
                        cgImageView(image)
                #endif
                }
            } else {
                unavailableView(title: "No Preview Available")
            }
        }
        .onChange(of: renderVersion, initial: true) { _, _ in
            updateOutput()
        }
    }

    private var displayedOutput: RenderOutput? {
        if let snapshot { return .other(snapshot) }
        guard var output else { return nil }
        while case .collection(let outputs) = output {
            guard let last = outputs.last else { return nil }
            output = last
        }
        return output
    }

    @ViewBuilder
    private func ansiView(_ text: String) -> some View {
        Text(text)
            .font(.system(.body, design: .monospaced))
            .frame(maxWidth: .infinity, alignment: .leading)
            .textSelection(.enabled)
            .padding(12)
            .background(
                .regularMaterial,
                in: RoundedRectangle(cornerRadius: 12)
            )
    }

    #if canImport(CoreGraphics)
        @ViewBuilder
        private func cgImageView(_ image: CGImage) -> some View {
            Image(image, scale: 1, label: Text("Environment frame"))
                .resizable()
                .interpolation(.none)
                .scaledToFit()
                .environmentPreviewClip()
        }
    #endif

    @ViewBuilder
    private func unavailableView(title: String) -> some View {
        ContentUnavailableView(
            title,
            systemImage: "eye.slash",
            description: Text(
                "This environment doesn't support preview rendering yet."
            )
        )
    }

    private func updateOutput() {
        guard snapshot == nil else { return }
        do {
            output = try env.render()
        } catch {
            output = nil
        }
    }
}

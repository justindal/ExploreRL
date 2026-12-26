import SwiftUI

extension EnvironmentValues {
    /// Agents whose newest version is only on this device, although sync is on.
    @Entry var agentsNotUploaded: Set<UUID> = []
}

private struct NotUploadedBadge: ViewModifier {
    let id: UUID
    let isCompact: Bool
    @Environment(\.agentsNotUploaded) private var agentsNotUploaded

    func body(content: Content) -> some View {
        content.overlay(alignment: .bottomTrailing) {
            if agentsNotUploaded.contains(id) {
                Image(systemName: "icloud.and.arrow.up")
                    .font(.app(isCompact ? .caption2 : .caption).weight(.semibold))
                    .foregroundStyle(Color(hex: 0x10182F))
                    .padding(isCompact ? 3 : 6)
                    .background(.white.opacity(0.92), in: .capsule)
                    .padding(isCompact ? 2 : 14)
                    .accessibilityLabel("Not in iCloud yet")
            }
        }
    }
}

extension View {
    func notUploadedBadge(_ id: UUID, isCompact: Bool = false) -> some View {
        modifier(NotUploadedBadge(id: id, isCompact: isCompact))
    }
}

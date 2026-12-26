import SwiftUI

/// Invites a person to sync once, and later says when something keeps sync from working.
struct LibrarySyncPanel: View {
    let sync: LibrarySyncViewModel
    @State private var confirmsAccount = false

    static func isNeeded(for sync: LibrarySyncViewModel?) -> Bool {
        sync.map { $0.showsInvite || $0.state.problem != nil } ?? false
    }

    var body: some View {
        if let problem = sync.state.problem {
            VStack(alignment: .leading, spacing: 14) {
                Label(problem, systemImage: "exclamationmark.icloud")
                    .labelStyle(SyncLabelStyle())
                    .font(.app(.subheadline))
                    .foregroundStyle(AppColor.ink)
                if sync.state.status == .otherAccount {
                    Button("Sync With This Account") { confirmsAccount = true }
                        .buttonStyle(.quietCapsuleAction)
                }
                if sync.state.canTryAgain {
                    Button("Try Again") { Task { await sync.refresh() } }
                        .buttonStyle(.quietCapsuleAction)
                }
            }
            .surfacePanel()
            .syncAccountConfirmation(isPresented: $confirmsAccount, sync: sync)
        } else if sync.showsInvite {
            invite
        }
    }

    private var invite: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Label("Your agents on every device", systemImage: "icloud")
                    .labelStyle(SyncLabelStyle())
                    .font(.app(.headline))
                    .foregroundStyle(AppColor.ink)
                    .accessibilityAddTraits(.isHeader)
                Text("Keep your saved agents in sync with iCloud. They use your own iCloud storage, and only you can see them.")
                    .font(.app(.subheadline))
                    .foregroundStyle(AppColor.secondaryInk)
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) { inviteButtons }
                VStack(spacing: 10) { inviteButtons }
            }
        }
        .surfacePanel()
    }

    @ViewBuilder
    private var inviteButtons: some View {
        Button("Turn On") { Task { await sync.turnOn() } }
            .buttonStyle(.capsuleAction)
        Button("Not Now") { withAnimation { sync.answerInvite() } }
            .buttonStyle(.quietCapsuleAction)
    }
}

/// Looks the same inside a list, which otherwise enlarges the icon and moves it.
private struct SyncLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            configuration.icon
            configuration.title
        }
    }
}

extension View {
    func syncAccountConfirmation(
        isPresented: Binding<Bool>, sync: LibrarySyncViewModel
    ) -> some View {
        confirmationDialog(
            "Sync with this iCloud account?", isPresented: isPresented, titleVisibility: .visible
        ) {
            Button("Sync") { Task { await sync.useCurrentAccount() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(
                "The agents on this \(DeviceKind.current.rawValue) are added to the account that is signed in now, together with the ones it already has."
            )
        }
    }
}

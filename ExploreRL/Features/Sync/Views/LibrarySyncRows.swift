import SwiftUI

struct LibrarySyncRows: View {
    let sync: LibrarySyncViewModel
    @State private var confirmsDelete = false
    @State private var confirmsAccount = false

    var body: some View {
        SettingsRowGroup {
            SettingsToggle(
                title: "Sync with iCloud", detail: sync.state.summary(isOn: sync.isOn), isOn: isOn)
            if sync.isOn, sync.state.status == .otherAccount {
                SettingsRow(title: "Sync with this account", accessory: .none) {
                    confirmsAccount = true
                }
                .syncAccountConfirmation(isPresented: $confirmsAccount, sync: sync)
            }
            if sync.isOn || sync.mayHaveCopies {
                deleteRow
            }
        }
        .alert("Couldn't Delete From iCloud", isPresented: hasDeleteError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(sync.deleteError ?? "")
        }
    }

    private var deleteRow: some View {
        Button { confirmsDelete = true } label: {
            SettingsRowLabel(
                title: sync.isDeletingCopies ? "Deleting from iCloud…" : "Delete agents from iCloud",
                accessory: .none)
        }
        .buttonStyle(.plain)
        .foregroundStyle(AppColor.declining)
        .disabled(!canDelete)
        .opacity(canDelete ? 1 : 0.4)
        .confirmationDialog(
            "Delete your agents from iCloud?", isPresented: $confirmsDelete,
            titleVisibility: .visible
        ) {
            Button("Delete From iCloud", role: .destructive) { Task { await sync.deleteCopies() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Sync turns off on all your devices. Each device keeps the agents it has now.")
        }
    }

    private var canDelete: Bool {
        !sync.isDeletingCopies && sync.state.status != .signedOut
            && sync.state.status != .otherAccount
    }

    private var isOn: Binding<Bool> {
        Binding(
            get: { sync.isOn },
            set: { isOn in Task { isOn ? await sync.turnOn() : await sync.turnOff() } })
    }

    private var hasDeleteError: Binding<Bool> {
        Binding(
            get: { sync.deleteError != nil },
            set: { if !$0 { sync.deleteError = nil } })
    }
}

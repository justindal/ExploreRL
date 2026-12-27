import SwiftUI

struct SaveSessionForm: View {
    let poster: EnvironmentPoster
    let summary: String
    let parentName: String?
    @Binding var name: String
    @Binding var updatesParent: Bool
    @FocusState private var isNaming: Bool
    @Environment(\.usesPosters) private var usesPosters

    var body: some View {
        if usesPosters {
            card
        } else {
            plain
        }
    }

    private var card: some View {
        PosterCard(poster: poster) {
            Text(updatesParent ? "Update" : "Name")
                .opacity(0.8)
            Group {
                if updatesParent, let parentName {
                    Text(parentName)
                } else {
                    posterField
                }
            }
            .font(.app(.title).bold())
            .frame(minHeight: 40)
            Text(summary)
                .opacity(0.8)
                .monospacedDigit()
        } content: {
            if let parentName {
                choices(parentName)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 4)
            }
        }
    }

    private var posterField: some View {
        HStack(spacing: 10) {
            TextField(
                "Agent name", text: $name,
                prompt: Text("Agent name").foregroundStyle(poster.ink.opacity(0.5))
            )
            .textFieldStyle(.plain)
            .tint(poster.ink)
            .submitLabel(.done)
            .focused($isNaming)
            if !isNaming {
                Button("Change name", systemImage: "pencil") { isNaming = true }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.plain)
                    .font(.app(.headline))
                    .frame(width: 36, height: 36)
                    .background(poster.ink.opacity(0.14), in: .circle)
            }
        }
    }

    private var plain: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let parentName {
                choices(parentName)
                    .padding(.horizontal, 8)
            }
            if !updatesParent {
                SheetTextField(title: "Agent name", text: $name)
            }
            Text(summary)
                .font(.app(.footnote))
                .foregroundStyle(AppColor.secondaryInk)
                .monospacedDigit()
                .padding(.horizontal, 8)
        }
    }

    private func choices(_ parentName: String) -> some View {
        SettingsRowGroup {
            ChoiceRow(title: "Keep as a new agent", isSelected: !updatesParent) {
                updatesParent = false
            }
            ChoiceRow(
                title: "Update \(parentName)", detail: "Replaces what it has learned so far.",
                isSelected: updatesParent
            ) {
                isNaming = false
                updatesParent = true
            }
        }
    }
}

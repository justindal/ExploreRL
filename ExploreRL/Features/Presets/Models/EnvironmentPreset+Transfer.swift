import CoreTransferable
import UniformTypeIdentifiers

nonisolated extension UTType {
    static let environmentPreset = UTType(
        exportedAs: "com.justindaludado.explorerl.xrlpreset", conformingTo: .json)
}

nonisolated extension EnvironmentPreset: Transferable {
    static let fileExtension = "xrlpreset"

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .environmentPreset) { preset in
            SentTransferredFile(try PresetStorage.shared.export(preset))
        }
        .suggestedFileName { "\(SessionName.fileName(for: $0.name)).\(fileExtension)" }
    }
}

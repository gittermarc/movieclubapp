import CoreTransferable
import Foundation
import UniformTypeIdentifiers

nonisolated protocol CollectionExportSaveKind: Sendable {
    static var contentType: UTType { get }
}

nonisolated enum CollectionExportSaveJSON: CollectionExportSaveKind {
    static let contentType = UTType.json
}

nonisolated enum CollectionExportSaveCSV: CollectionExportSaveKind {
    static let contentType = UTType.commaSeparatedText
}

/// A typed request for one already prepared file. Neither SwiftUI state nor
/// the transferable holds a copy of the bytes or a file-system location.
nonisolated struct CollectionExportSaveDocument<Kind: CollectionExportSaveKind>: Transferable {
    private let item: CollectionExportShareItem
    let defaultName: String

    @MainActor
    init?(_ item: CollectionExportShareItem) {
        guard item.typeIdentifier == Kind.contentType.identifier,
              let dot = item.filename.lastIndex(of: ".") else { return nil }
        self.item = item
        // The system supplies the suffix from the single allowed type.
        defaultName = String(item.filename.prefix(upTo: dot))
    }

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: Kind.contentType) { (document: Self) in
            try await document.contents()
        }
    }

    @MainActor
    func contents() throws -> Data {
        guard !Task.isCancelled, let data = item.read() else { throw CocoaError(.userCancelled) }
        return data
    }
}

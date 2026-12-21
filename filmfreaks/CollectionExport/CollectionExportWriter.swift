import Foundation

/// Only the selected document, exact format and budget reach the local encoder.
nonisolated struct CollectionExportWriter: Sendable {
    let encode: @Sendable (CollectionExportDocument, CollectionExportFormat, Int) async throws -> CollectionExportFile

    static let standard = Self { document, format, byteLimit in
        switch format {
        case .json:
            return try await CollectionExportJSON.encode(document, byteLimit: byteLimit)
        case .csv(let separator):
            return try await CollectionExportCSV.encode(document, separator: separator, byteLimit: byteLimit)
        }
    }
}

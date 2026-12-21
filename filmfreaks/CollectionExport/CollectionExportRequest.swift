import Foundation

/// Immutable choices tied to exactly one authorization generation. No payload.
nonisolated struct CollectionExportRequest: Sendable {
    let openingID: UUID
    let generation: UUID
    let options: CollectionExportOptions
    let format: CollectionExportFormat
    let schemaVersion = 1

    func matches(_ preview: CollectionExportPreview) -> Bool {
        guard let selection = try? options.resolved() else { return false }
        return preview.schemaVersion == schemaVersion && preview.format == format
            && preview.selection == selection
            && preview.excludedBacklogRatings == options.excludedBacklogRatings
            && preview.reducedToFilmsOnly == options.reducedToFilmsOnly
    }
}

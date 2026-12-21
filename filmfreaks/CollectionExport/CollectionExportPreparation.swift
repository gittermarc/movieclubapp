import Foundation

/// The opening retains this pair only. No source, inventory or document survives here.
nonisolated final class CollectionExportPrepared: Sendable {
    let preview: CollectionExportPreview
    let file: CollectionExportFile

    fileprivate init(preview: CollectionExportPreview, file: CollectionExportFile) {
        self.preview = preview
        self.file = file
    }
}

nonisolated enum CollectionExportPreparation {
    /// Stay in the caller's cancellable task while moving all scans off the main actor.
    @concurrent
    static func prepare(
        source: CollectionExportSource, options: CollectionExportOptions,
        format: CollectionExportFormat, time: CollectionExportTime,
        writer: CollectionExportWriter, byteLimit: Int,
        isCurrent: @MainActor @Sendable () -> Bool
    ) async throws -> CollectionExportPrepared? {
        try await checkpoint(isCurrent)
        let inventory = try await source.validated()
        try await checkpoint(isCurrent)
        let projection = try await CollectionExportProjector.project(inventory, options: options, time: time)
        try await checkpoint(isCurrent)
        guard !projection.document.films.isEmpty else { return nil }
        guard byteLimit > 0 else { throw CollectionExportFileError.byteLimitExceeded }

        let file = try await writer.encode(projection.document, format, byteLimit)
        try await checkpoint(isCurrent)
        guard file.byteCount <= byteLimit else { throw CollectionExportFileError.byteLimitExceeded }
        guard file.byteCount > 0, file.format == format.fileFormat, file.separator == format.separator else {
            throw CollectionExportFileError.encodingFailed
        }
        let preview = try CollectionExportPreview(projection: projection, format: format, file: file)
        try Task.checkCancellation()
        return CollectionExportPrepared(preview: preview, file: file)
    }

    private static func checkpoint(_ isCurrent: @MainActor @Sendable () -> Bool) async throws {
        try Task.checkCancellation()
        guard await isCurrent() else { throw CancellationError() }
        try Task.checkCancellation()
    }
}

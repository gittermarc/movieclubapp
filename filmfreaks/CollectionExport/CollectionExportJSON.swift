import Foundation

/// PR02 has already selected and ordered the rows. No domain models cross this API.
nonisolated enum CollectionExportJSON {
    @concurrent
    static func encode(
        _ document: CollectionExportDocument,
        byteLimit: Int = CollectionExportFile.defaultByteLimit
    ) async throws(CollectionExportFileError) -> CollectionExportFile {
        try CollectionExportBytes.build(format: .json, byteLimit: byteLimit) { output in
            try output.jsonDocument(document)
        }
    }
}

private nonisolated extension CollectionExportBytes {
    mutating func jsonDocument(_ document: CollectionExportDocument) throws {
        try CollectionExportV1.document(document)
        try writeASCII("{\"schemaVersion\":")
        try jsonNumber(document.schemaVersion)
        try writeASCII(",\"exportedAt\":")
        try jsonDate(document.exportedAt)
        try writeASCII(",\"timeZone\":")
        try jsonText(document.timeZone)
        try writeASCII(",\"selection\":")
        try jsonSelection(document.selection)
        try writeASCII(",\"films\":[")
        for (index, film) in document.films.enumerated() {
            try Self.checkCancellation()
            if index != 0 { try writeASCII(",") }
            try jsonFilm(film, selection: document.selection)
        }
        try writeASCII("]}")
    }

    mutating func jsonSelection(_ selection: CollectionExportSelection) throws {
        try CollectionExportV1.selection(selection)
        try writeASCII("{\"movies\":")
        try jsonText(selection.movies.rawValue)
        try writeASCII(",\"ratings\":")
        try jsonText(selection.ratings.rawValue)
        try writeASCII(",\"backlogRatings\":")
        try jsonBoolean(selection.backlogRatings)
        try writeASCII(",\"reviewerNames\":")
        try jsonBoolean(selection.reviewerNames)
        try writeASCII(",\"comments\":")
        try jsonBoolean(selection.comments)
        try writeASCII(",\"locations\":")
        try jsonBoolean(selection.locations)
        try writeASCII("}")
    }
}

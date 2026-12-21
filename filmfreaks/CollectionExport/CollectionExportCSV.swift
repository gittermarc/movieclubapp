import Foundation

nonisolated enum CollectionExportCSVSeparator: UInt8, CaseIterable, Sendable {
    case semicolon = 59
    case comma = 44
}

/// Both dialects consume only the immutable PR02 projection.
nonisolated enum CollectionExportCSV {
    @concurrent
    static func encode(
        _ document: CollectionExportDocument, separator: CollectionExportCSVSeparator,
        byteLimit: Int = CollectionExportFile.defaultByteLimit
    ) async throws(CollectionExportFileError) -> CollectionExportFile {
        try CollectionExportBytes.build(format: .csv, byteLimit: byteLimit, separator: separator) { output in
            try output.csvDocument(document, separator: separator)
        }
    }
}

nonisolated extension CollectionExportBytes {
    mutating func csvDocument(
        _ document: CollectionExportDocument, separator: CollectionExportCSVSeparator
    ) throws {
        try CollectionExportV1.document(document)
        try CollectionExportV1.selection(document.selection)
        try CollectionExportV1.date(document.exportedAt, dayOnly: false)
        try write(0xEF)
        try write(0xBB)
        try write(0xBF)
        try csvRecord(separator) { output, column in
            try output.writeASCII(column.rawValue)
        }

        for film in document.films {
            try Self.checkCancellation()
            try CollectionExportV1.film(film, selection: document.selection)
            if film.ratings.isEmpty {
                try csvRecord(separator) { output, column in
                    try column.write(to: &output, document: document, film: film, rating: nil)
                }
            } else {
                for rating in film.ratings {
                    try Self.checkCancellation()
                    try CollectionExportV1.rating(rating, selection: document.selection)
                    try csvRecord(separator) { output, column in
                        try column.write(to: &output, document: document, film: film, rating: rating)
                    }
                }
            }
        }
    }

    private mutating func csvRecord(
        _ separator: CollectionExportCSVSeparator,
        field: (inout CollectionExportBytes, CollectionExportCSVColumn) throws -> Void
    ) throws {
        for column in CollectionExportCSVColumn.order {
            if column != .schemaVersion { try write(separator.rawValue) }
            try write(34)
            try field(&self, column)
            try write(34)
        }
        try write(13)
        try write(10)
    }
}

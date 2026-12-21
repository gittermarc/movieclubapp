import Foundation

/// The two CSV dialects are distinct choices even though they share a file extension.
nonisolated enum CollectionExportFormat: Equatable, Sendable {
    case json
    case csv(CollectionExportCSVSeparator)

    var fileFormat: CollectionExportFileFormat {
        switch self {
        case .json: return .json
        case .csv: return .csv
        }
    }

    var separator: CollectionExportCSVSeparator? {
        guard case .csv(let value) = self else { return nil }
        return value
    }

    var title: String {
        switch self {
        case .json: return "JSON"
        case .csv(.semicolon): return "CSV · Semikolon"
        case .csv(.comma): return "CSV · Komma"
        }
    }
}

#if DEBUG && targetEnvironment(simulator)
import Foundation
import UniformTypeIdentifiers

/// The UI test specifies the expected result independently of what it taps.
/// Neither the selected preview nor the received payload determines this choice.
nonisolated enum AppShellUITestExportScenario: String, Sendable {
    case clubJSON = "club-json"
    case clubSemicolon = "club-semicolon"
    case clubComma = "club-comma"
    case restrictCSV = "restrict-csv"
    case groupB = "group-b"
    case minimal, personal, retry

    @MainActor static var active: Self? {
        guard AppShellUITestConfiguration.usesExport, !AppShellUITestConfiguration.holdsExport,
              !AppShellUITestConfiguration.exportWithoutProfile else { return nil }
        let arguments = ProcessInfo.processInfo.arguments
        let flags = arguments.indices.filter { arguments[$0] == "-shell-ui-export-share" }
        guard flags.count == 1, let index = flags.first, arguments.indices.contains(index + 1) else { return nil }
        return Self(rawValue: arguments[index + 1])
    }

    private var format: CollectionExportFormat {
        switch self {
        case .clubJSON, .minimal, .retry, .groupB: .json
        case .clubSemicolon, .restrictCSV: .csv(.semicolon)
        case .clubComma, .personal: .csv(.comma)
        }
    }

    var typeIdentifier: String {
        format == .json ? UTType.json.identifier : UTType.commaSeparatedText.identifier
    }

    var filename: String {
        format == .json ? "TMC-Sammlung-20260930-120000Z.json" : "TMC-Sammlung-20260930-120000Z.csv"
    }

    private var selection: CollectionExportSelection {
        switch self {
        case .minimal:
            CollectionExportSelection(movies: .both, ratings: .none, backlogRatings: false,
                                      reviewerNames: false, comments: false, locations: false)
        case .personal:
            CollectionExportSelection(movies: .watched, ratings: .mine, backlogRatings: false,
                                      reviewerNames: true, comments: false, locations: false)
        case .restrictCSV:
            CollectionExportSelection(movies: .both, ratings: .all, backlogRatings: false,
                                      reviewerNames: false, comments: false, locations: false)
        case .clubJSON, .clubSemicolon, .clubComma, .retry, .groupB:
            CollectionExportSelection(movies: .both, ratings: .all, backlogRatings: true,
                                      reviewerNames: true, comments: true, locations: true)
        }
    }

    /// Encode only synthetic expectations. The real provider never reads these bytes.
    @concurrent
    func expectedFile() async throws -> CollectionExportFile {
        let document = AppShellUITestExportReference.document(selection: selection, otherGroup: self == .groupB)
        return try await CollectionExportWriter.standard.encode(document, format, CollectionExportFile.defaultByteLimit)
    }
}
#endif

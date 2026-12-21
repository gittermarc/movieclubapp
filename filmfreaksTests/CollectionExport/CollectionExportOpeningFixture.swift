#if targetEnvironment(simulator)
import Foundation
@testable import filmfreaks

@MainActor
extension CollectionExportTestStores {
    func openExport(
        writer: CollectionExportWriter = .standard, byteLimit: Int = CollectionExportFile.defaultByteLimit
    ) -> CollectionExportOpening {
        CollectionExportOpening(
            movies: movies, users: users, groups: groups, expected: movies.ratingWriteContext,
            time: {
                CollectionExportTime(
                    exportedAt: CollectionExportHistory.now, calendar: Calendar(identifier: .gregorian),
                    timeZone: .gmt, locale: Locale(identifier: "de_DE")
                )
            },
            writer: writer, byteLimit: byteLimit, ownsTarget: { _ in true }
        )
    }
}
#endif

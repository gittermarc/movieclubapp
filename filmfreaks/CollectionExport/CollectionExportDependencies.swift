import Foundation
internal import SwiftUI

nonisolated struct CollectionExportDependencies: Sendable {
    let time: @MainActor @Sendable () -> CollectionExportTime
    let writer: CollectionExportWriter

    static let device = Self(time: {
        CollectionExportTime(exportedAt: Date(), calendar: .current, timeZone: .current, locale: .current)
    }, writer: .standard)
}

private nonisolated struct CollectionExportDependenciesKey: EnvironmentKey {
    static let defaultValue: CollectionExportDependencies? = nil
}

extension EnvironmentValues {
    var collectionExportDependencies: CollectionExportDependencies? {
        get { self[CollectionExportDependenciesKey.self] }
        set { self[CollectionExportDependenciesKey.self] = newValue }
    }
}

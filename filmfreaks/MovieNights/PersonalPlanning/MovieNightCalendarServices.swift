import Foundation
internal import SwiftUI

@MainActor
struct MovieNightCalendarServices {
    var history: @MainActor () -> MovieNightCalendarHistoryStore
    var editor: MovieNightCalendarEditorFactory
    var now: @MainActor () -> Date

    static var live: Self {
        Self(history: { MovieNightCalendarHistoryStore.shared }, editor: .live, now: { Date() })
    }
}

private nonisolated struct MovieNightCalendarServicesKey: EnvironmentKey {
    static let defaultValue: MovieNightCalendarServices? = nil
}

extension EnvironmentValues {
    var movieNightCalendarServices: MovieNightCalendarServices? {
        get { self[MovieNightCalendarServicesKey.self] }
        set { self[MovieNightCalendarServicesKey.self] = newValue }
    }
}

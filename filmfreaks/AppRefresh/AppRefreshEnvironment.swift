internal import SwiftUI

typealias AppRefreshAction = @MainActor @Sendable (AppRefreshReason, MovieRatingWriteContext) async -> AppRefreshResult

private nonisolated struct AppRefreshActionKey: EnvironmentKey {
    static let defaultValue: AppRefreshAction? = nil
}

extension EnvironmentValues {
    var appRefreshAction: AppRefreshAction? {
        get { self[AppRefreshActionKey.self] }
        set { self[AppRefreshActionKey.self] = newValue }
    }
}

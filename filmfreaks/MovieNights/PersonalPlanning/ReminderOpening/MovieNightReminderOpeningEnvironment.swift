internal import SwiftUI

private nonisolated struct MovieNightReminderOpeningKey: EnvironmentKey {
    static let defaultValue: MovieNightReminderProcessOwner? = nil
}

extension EnvironmentValues {
    var movieNightReminderOpening: MovieNightReminderProcessOwner? {
        get { self[MovieNightReminderOpeningKey.self] }
        set { self[MovieNightReminderOpeningKey.self] = newValue }
    }
}

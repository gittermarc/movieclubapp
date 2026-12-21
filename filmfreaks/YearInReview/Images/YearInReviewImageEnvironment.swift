internal import SwiftUI

private nonisolated struct YearInReviewImageClientKey: EnvironmentKey {
    static let defaultValue = YearInReviewImageClient.empty
}

extension EnvironmentValues {
    var yearInReviewImageClient: YearInReviewImageClient {
        get { self[YearInReviewImageClientKey.self] }
        set { self[YearInReviewImageClientKey.self] = newValue }
    }
}

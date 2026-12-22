import Combine
import Foundation
internal import SwiftUI

/// A rights provider issues one stable grant for one film and one approved
/// public artwork key. It must revoke it before replacing or withdrawing the
/// source. A later approval always requires a fresh instance.
@MainActor
final class YearInReviewCoverGrant {
    let filmID: UUID
    let posterPath: String
    private(set) var valid = true
    private let withdrawn = PassthroughSubject<Void, Never>()

    init(filmID: UUID, posterPath: String) {
        self.filmID = filmID
        self.posterPath = posterPath
    }

    func observe(_ action: @escaping @MainActor () -> Void) -> AnyCancellable {
        withdrawn.sink { _ in action() }
    }

    func revoke() {
        guard valid else { return }
        valid = false
        withdrawn.send()
    }
}

/// No redistribution grant is documented for third-party posters in this
/// project. The default applies to the live app as well as uninjected hosts.
nonisolated struct YearInReviewCoverPolicy: Sendable {
    typealias Resolve = @MainActor @Sendable (UUID) -> YearInReviewCoverGrant?
    private let resolve: Resolve

    init(_ resolve: @escaping Resolve) { self.resolve = resolve }
    static let denied = Self { _ in nil }

    @MainActor
    func grant(for winner: UUID?) -> YearInReviewCoverGrant? {
        guard let winner, let grant = resolve(winner), grant.valid, grant.filmID == winner,
              YearInReviewImagePath.checked(grant.posterPath) == grant.posterPath else { return nil }
        return grant
    }
}

private nonisolated struct YearInReviewCoverPolicyKey: EnvironmentKey {
    static let defaultValue = YearInReviewCoverPolicy.denied
}

extension EnvironmentValues {
    var yearInReviewCoverPolicy: YearInReviewCoverPolicy {
        get { self[YearInReviewCoverPolicyKey.self] }
        set { self[YearInReviewCoverPolicyKey.self] = newValue }
    }
}

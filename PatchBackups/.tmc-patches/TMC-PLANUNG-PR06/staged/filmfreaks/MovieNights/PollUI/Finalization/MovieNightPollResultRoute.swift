import Combine
import Foundation
internal import SwiftUI

/// A link follows the reserved ID only while the original personal activation
/// and source lifetime remain valid across the existing close/checkpoint path.
@MainActor
final class MovieNightPollResultRoute {
    let context: MovieRatingWriteContext
    let eventID: UUID
    private let identity: MovieNightPresentationIdentity
    private let nights: MovieNightStore
    private let groupID: String
    private let pollID: UUID
    private let operationID: UUID
    private var retired = false
    private var observations: [AnyCancellable] = []

    init?(poll: MovieNightPoll, movies: MovieStore, users: UserStore, nights: MovieNightStore) {
        guard let plan = try? poll.finalizationPlan(),
              movies.ratingWriteContext.groupId == poll.groupId,
              nights.events(for: poll.groupId).filter({ $0.id == poll.resultEventID }).count == 1 else { return nil }
        identity = MovieNightPresentationIdentity(movies: movies, users: users, nights: nights)
        context = identity.context
        self.nights = nights
        groupID = poll.groupId
        pollID = poll.id
        eventID = poll.resultEventID
        operationID = plan.operationID
        guard identity.isCurrent else { return nil }
        observations.append(nights.$pollsByGroup.dropFirst().sink { [weak self] groups in
            guard let self else { return }
            let candidates = (groups[poll.groupId] ?? []).filter { $0.id == poll.id }
            let currentPlan = try? candidates.first?.finalizationPlan()
            if candidates.count != 1 || currentPlan?.operationID != self.operationID {
                self.retired = true
            }
        })
        observations.append(nights.$eventsByGroup.dropFirst().sink { [weak self] groups in
            if (groups[poll.groupId] ?? []).filter({ $0.id == poll.resultEventID }).count != 1 { self?.retired = true }
        })
    }

    var isCurrent: Bool {
        guard !retired, identity.isCurrent,
              let poll = nights.pollsByGroup[groupID]?.first(where: { $0.id == pollID }),
              let plan = try? poll.finalizationPlan(), plan.operationID == operationID,
              plan.resultEvent.id == eventID else { return false }
        return nights.events(for: groupID).filter { $0.id == eventID }.count == 1
    }
}

nonisolated struct MovieNightPollResultAction: Sendable {
    let perform: @MainActor @Sendable (MovieNightPollResultRoute) -> Void
    @MainActor func callAsFunction(_ route: MovieNightPollResultRoute) { perform(route) }
}

private nonisolated struct MovieNightPollResultActionKey: EnvironmentKey {
    static let defaultValue = MovieNightPollResultAction(perform: { _ in })
}

extension EnvironmentValues {
    var movieNightPollResultAction: MovieNightPollResultAction {
        get { self[MovieNightPollResultActionKey.self] }
        set { self[MovieNightPollResultActionKey.self] = newValue }
    }
}

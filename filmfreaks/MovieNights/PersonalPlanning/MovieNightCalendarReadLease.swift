import Combine
import Foundation

/// A monotonic personal read lease. It never wraps or creates a write permit.
@MainActor
final class MovieNightCalendarReadLease: ObservableObject, MovieNightCalendarReadAdmission {
    let context: MovieRatingWriteContext
    let memberID: UUID
    let source: MovieNightCalendarSource
    @Published private(set) var isRetired = false
    var retirement: AnyPublisher<Bool, Never> { $isRetired.eraseToAnyPublisher() }

    private let movies: MovieStore
    private let users: UserStore
    private let nights: MovieNightStore
    private let groups: CloudKitGroupStore?
    private let profileActivationID: UUID
    private let storeActivationID: UUID
    private let refreshSessionID: UUID
    private let runtimeID: UUID?
    private let routingRevision: UUID?
    private let memberIDs: Set<UUID>
    private let now: @MainActor () -> Date
    private var retired = false
    private var observations: [AnyCancellable] = []

    init(expectedEvent: MovieNightEvent, context: MovieRatingWriteContext, memberID: UUID,
         movies: MovieStore, users: UserStore, nights: MovieNightStore,
         groups: CloudKitGroupStore? = nil, groupName: String? = nil,
         now: @escaping @MainActor () -> Date = { Date() }) throws {
        self.context = context
        self.memberID = memberID
        self.movies = movies
        self.users = users
        self.nights = nights
        self.groups = groups
        self.now = now
        profileActivationID = users.groupActivationID
        storeActivationID = nights.activationRevision
        refreshSessionID = nights.refreshSessionID
        runtimeID = groups?.discoveryTicket.runtimeID
        routingRevision = groups?.discoveryTicket.contextRevision
        memberIDs = Set(users.users.map(\.id))
        source = try MovieNightCalendarSource(event: expectedEvent,
            groupName: groupName ?? movies.currentGroupName ?? expectedEvent.groupId)
        guard contextIsCurrent, sourceIsCurrent(events: nights.eventsByGroup,
            responses: nights.responsesByGroup) else { throw MovieNightCalendarError.invalidContext }
        observe()
        nights.personalCalendarLeases.removeAll { $0.value == nil }
        nights.personalCalendarLeases.append(MovieNightCalendarWeakLease(self))
    }

    var isCurrent: Bool {
        guard !retired else { return false }
        guard contextIsCurrent, sourceIsCurrent(events: nights.eventsByGroup,
            responses: nights.responsesByGroup) else { invalidate(); return false }
        return true
    }

    func invalidate() {
        guard !retired else { return }
        // Publish only after revoking the underlying right. A subscriber may
        // synchronously ask this lease to invalidate again while closing UI.
        retired = true
        isRetired = true
    }

    private var contextIsCurrent: Bool {
        guard let groupID = context.groupId, groupID == source.event.groupId,
              movies.ratingWriteContext == context, users.currentGroupId == groupID,
              users.groupActivationID == profileActivationID, users.selectedUser?.id == memberID,
              Set(users.users.map(\.id)) == memberIDs, memberIDs.contains(memberID),
              nights.activeContext == context, nights.activationRevision == storeActivationID,
              nights.refreshSessionID == refreshSessionID else { return false }
        if let groups {
            guard groups.discoveryTicket.runtimeID == runtimeID,
                  groups.discoveryTicket.contextRevision == routingRevision,
                  MovieNightCalendarReadAccess.hasValidRoute(groupID: groupID, groups: groups),
                  MovieNightCalendarReadAccess.permits(groups.discovery, groupID: groupID) else { return false }
        }
        return true
    }

    private func sourceIsCurrent(events: [String: [MovieNightEvent]],
                                 responses: [String: [MovieNightResponse]]) -> Bool {
        let event = source.event
        guard let current = try? MovieNightCalendarEligibility.validate(eventID: event.id,
            groupID: event.groupId, events: events[event.groupId] ?? [],
            responses: responses[event.groupId] ?? [], memberIDs: memberIDs, now: now()) else { return false }
        return current == event && (try? current.termIdentity()) == source.term
    }

    private func observe() {
        observations.append(movies.$currentGroupId.removeDuplicates().dropFirst()
            .sink { [weak self] _ in self?.invalidate() })
        observations.append(movies.$ratingGroupActivationID.removeDuplicates().dropFirst()
            .sink { [weak self] _ in self?.invalidate() })
        observations.append(movies.$currentGroupName.removeDuplicates().dropFirst()
            .sink { [weak self] _ in self?.invalidate() })
        observations.append(users.$selectedUser.map { $0?.id }.removeDuplicates().dropFirst()
            .sink { [weak self] _ in self?.invalidate() })
        observations.append(users.$groupActivationID.removeDuplicates().dropFirst()
            .sink { [weak self] _ in self?.invalidate() })
        observations.append(users.$users.map { Set($0.map(\.id)) }.removeDuplicates().dropFirst()
            .sink { [weak self] _ in self?.invalidate() })
        observations.append(nights.$eventsByGroup.dropFirst().sink { [weak self] events in
            guard let self, !self.sourceIsCurrent(events: events, responses: self.nights.responsesByGroup) else { return }
            self.invalidate()
        })
        observations.append(nights.$responsesByGroup.dropFirst().sink { [weak self] responses in
            guard let self, !self.sourceIsCurrent(events: self.nights.eventsByGroup, responses: responses) else { return }
            self.invalidate()
        })
        if let groups {
            observations.append(groups.$discovery.dropFirst().sink { [weak self] result in
                guard let self else { return }
                if result.ticket.runtimeID != self.runtimeID || result.ticket.contextRevision != self.routingRevision
                    || !MovieNightCalendarReadAccess.permits(result, groupID: self.source.event.groupId) {
                    self.invalidate()
                }
            })
        }
    }
}

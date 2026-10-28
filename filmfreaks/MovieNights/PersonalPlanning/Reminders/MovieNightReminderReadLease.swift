import Combine
import Foundation

/// Read admission for editing the personal preference, including turning off a
/// paused/proposed/past evening. Scheduling eligibility remains a separate rule.
@MainActor
final class MovieNightReminderReadLease: MovieNightReminderAdmission {
    let key: MovieNightReminderKey
    let source: MovieNightCalendarSource
    @Published private(set) var isRetired = false
    var retirement: AnyPublisher<Bool, Never> { $isRetired.eraseToAnyPublisher() }

    private let context: MovieRatingWriteContext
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
    private let responses: [MovieNightResponse]
    private var observations: [AnyCancellable] = []

    init(expectedEvent: MovieNightEvent, context: MovieRatingWriteContext, memberID: UUID,
         movies: MovieStore, users: UserStore, nights: MovieNightStore,
         groups: CloudKitGroupStore? = nil, groupName: String? = nil) throws {
        self.context = context
        self.movies = movies
        self.users = users
        self.nights = nights
        self.groups = groups
        key = MovieNightReminderKey(groupID: expectedEvent.groupId,
            memberID: memberID, eventID: expectedEvent.id)
        source = try MovieNightCalendarSource(event: expectedEvent,
            groupName: groupName ?? movies.currentGroupName ?? expectedEvent.groupId)
        profileActivationID = users.groupActivationID
        storeActivationID = nights.activationRevision
        refreshSessionID = nights.refreshSessionID
        runtimeID = groups?.discoveryTicket.runtimeID
        routingRevision = groups?.discoveryTicket.contextRevision
        memberIDs = Set(users.users.map(\.id))
        responses = nights.responsesByGroup[expectedEvent.groupId] ?? []
        guard contextIsCurrent, sourceIsCurrent(events: nights.eventsByGroup),
              responsesAreCurrent(nights.responsesByGroup) else {
            throw MovieNightCalendarError.invalidContext
        }
        observe()
        nights.personalReminderLeases.removeAll { $0.value == nil }
        nights.personalReminderLeases.append(MovieNightReminderWeakLease(self))
    }

    var isCurrent: Bool {
        guard !isRetired else { return false }
        guard contextIsCurrent, sourceIsCurrent(events: nights.eventsByGroup),
              responsesAreCurrent(nights.responsesByGroup) else {
            invalidate()
            return false
        }
        return true
    }

    func invalidate() { isRetired = true }

    func matches(_ facts: MovieNightReminderSourceFacts) -> Bool {
        isCurrent && facts.event == source.event && facts.event.groupId == key.groupID
            && facts.event.id == key.eventID && (try? facts.event.termIdentity()) == source.term
            && facts.memberIDs == memberIDs && facts.responses == responses
    }

    private var contextIsCurrent: Bool {
        guard key.isValid, context.groupId == key.groupID,
              movies.ratingWriteContext == context, users.currentGroupId == key.groupID,
              users.groupActivationID == profileActivationID,
              users.selectedUser?.id == key.memberID,
              Set(users.users.map(\.id)) == memberIDs, memberIDs.contains(key.memberID),
              nights.isLoaded, nights.activeContext == context,
              nights.activationRevision == storeActivationID,
              nights.refreshSessionID == refreshSessionID else { return false }
        if let groups {
            guard groups.discoveryTicket.runtimeID == runtimeID,
                  groups.discoveryTicket.contextRevision == routingRevision,
                  MovieNightCalendarReadAccess.hasValidRoute(groupID: key.groupID, groups: groups),
                  MovieNightCalendarReadAccess.permits(groups.discovery, groupID: key.groupID) else { return false }
        }
        return true
    }

    private func sourceIsCurrent(events: [String: [MovieNightEvent]]) -> Bool {
        let matches = (events[key.groupID] ?? []).filter { $0.id == key.eventID }
        guard matches.count == 1, let event = matches.first else { return false }
        return event == source.event && event.groupId == key.groupID
            && (try? event.termIdentity()) == source.term
    }

    private func responsesAreCurrent(_ values: [String: [MovieNightResponse]]) -> Bool {
        (values[key.groupID] ?? []) == responses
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
        observations.append(nights.$isLoaded.removeDuplicates().dropFirst()
            .sink { [weak self] _ in self?.invalidate() })
        observations.append(nights.$eventsByGroup.dropFirst().sink { [weak self] events in
            guard let self, !self.sourceIsCurrent(events: events) else { return }
            self.invalidate()
        })
        observations.append(nights.$responsesByGroup.dropFirst().sink { [weak self] values in
            guard let self, !self.responsesAreCurrent(values) else { return }
            self.invalidate()
        })
        if let groups {
            observations.append(groups.$discovery.dropFirst().sink { [weak self] result in
                guard let self else { return }
                if result.ticket.runtimeID != self.runtimeID || result.ticket.contextRevision != self.routingRevision
                    || !MovieNightCalendarReadAccess.permits(result, groupID: self.key.groupID) {
                    self.invalidate()
                }
            })
        }
    }
}

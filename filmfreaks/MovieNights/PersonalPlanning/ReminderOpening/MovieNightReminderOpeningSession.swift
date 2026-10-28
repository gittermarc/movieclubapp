import Combine
import Foundation

/// One explicit opening attempt. It borrows the domain owners and has no
/// persistence, refresh, profile selection or presentation responsibilities.
@MainActor
final class MovieNightReminderOpeningSession {
    let origin: MovieNightReminderOpeningContext
    private(set) var needsProfileSelection = false
    private(set) var isRetired = false
    private let movies: MovieStore
    private let users: UserStore
    private let nights: MovieNightStore
    private let owner: MovieNightReminderProcessOwner?
    private var context: MovieRatingWriteContext
    private let selectionRevision: UUID
    private var isAdopting = false
    private var hasSeenTarget = false
    private var sourceWasInvalidated = false
    private var initialNote: String?
    private var initialMovieTitle: String?
    private var observations: [AnyCancellable] = []

    init(origin: MovieNightReminderOpeningContext, movies: MovieStore,
         users: UserStore, nights: MovieNightStore, owner: MovieNightReminderProcessOwner?) {
        self.origin = origin
        self.movies = movies
        self.users = users
        self.nights = nights
        self.owner = owner
        context = movies.ratingWriteContext
        selectionRevision = SelectedUserSelectionStore.selectionRevision(
            groupId: origin.payload.groupID, defaults: users.defaults)
        inspect(events: nights.eventsByGroup)
        observe()
    }

    func check(_ stage: AppPushNavigationStage) -> String? {
        if sourceWasInvalidated { return MovieNightReminderOpeningVerifier.obsoleteMessage }
        guard !isRetired, movies.ratingWriteContext == context else {
            return "Gruppe, Profil oder Filmabend wurde während des Öffnens geändert. Bitte öffne die Erinnerung ausdrücklich erneut."
        }
        guard selectionRevision == SelectedUserSelectionStore.selectionRevision(
            groupId: origin.payload.groupID, defaults: users.defaults) else {
            isRetired = true
            return profileRequired()
        }
        // Exact persisted target mapping is required even before switching from
        // another group. No legacy/name/first-member fallback grants authority.
        guard SelectedUserSelectionStore.selectedUserId(groupId: origin.payload.groupID,
            defaults: users.defaults) == origin.payload.recipientID else { return profileRequired() }
        if users.currentGroupId == origin.payload.groupID,
           users.selectedUser?.id != origin.payload.recipientID { return profileRequired() }
        guard let owner else {
            return "Die persönliche Erinnerung kann gerade nicht sicher geprüft werden. Bitte öffne sie erneut."
        }
        let check = owner.openingCheck(origin, requireCurrentTarget: stage == .afterRefresh)
        if case .profileRequired = check { needsProfileSelection = true }
        if case .waitingForLocalStore = check {
            return "Die Filmabende werden noch geladen. Bitte öffne die Erinnerung danach erneut."
        }
        return check.message
    }

    /// Only the coordinator's already verified activation may rebase epochs.
    /// This closure is synchronous: user interaction cannot occur inside it.
    func adoptingActivation(_ operation: () -> MovieRatingWriteContext) -> MovieRatingWriteContext {
        isAdopting = true
        let activation = operation()
        context = activation
        isAdopting = false
        return activation
    }

    private func profileRequired() -> String {
        needsProfileSelection = true
        let choice = (try? owner?.preferences.snapshot())?.first { $0.key == origin.payload.key }
        let member = choice?.evidence?.message?.memberName ?? choice?.memberName ?? "Unbekanntes Profil"
        let group = choice?.evidence?.message?.groupName ?? origin.payload.groupID
        return "Diese Erinnerung gehört zu \(member) (Profil \(origin.payload.recipientID.uuidString)) in \(group) (Gruppe \(origin.payload.groupID)). Wähle Gruppe und Profil manuell und öffne die Erinnerung danach erneut."
    }

    private func retire() {
        guard !isAdopting else { return }
        isRetired = true
    }

    private func retireProfile() {
        guard !isAdopting else { return }
        needsProfileSelection = true
        isRetired = true
    }

    private func inspect(events: [String: [MovieNightEvent]]) {
        let matches = (events[origin.payload.groupID] ?? []).filter { $0.id == origin.payload.eventID }
        if matches.isEmpty {
            if hasSeenTarget { retireSource() }
            return
        }
        guard matches.count == 1, let event = matches.first,
              event.groupId == origin.payload.groupID, event.completionPayload == nil,
              event.status != .cancelled, event.planningIssue == nil, event.schedulingIssue == nil,
              (try? event.termIdentity()) == origin.payload.term else {
            retireSource()
            return
        }
        let note = cleaned(event.note), title = cleaned(event.suggestedMovie?.title)
        if hasSeenTarget, initialNote != note || initialMovieTitle != title { retireSource() }
        if !hasSeenTarget {
            initialNote = note
            initialMovieTitle = title
        }
        hasSeenTarget = true
        inspectResponses(nights.responsesByGroup, event: event)
    }

    private func inspectResponses(_ values: [String: [MovieNightResponse]], event: MovieNightEvent? = nil) {
        guard let event = event ?? nights.eventsByGroup[origin.payload.groupID]?.first(where: {
            $0.id == origin.payload.eventID
        }) else { return }
        let responses = values[origin.payload.groupID] ?? []
        let own = responses.filter { $0.eventId == event.id && $0.userId == origin.payload.recipientID }
            .max { MovieNightEffectiveResponses.prefers(
                MovieNightEffectiveResponses.project(event: event, response: $1), at: $1.respondedAt,
                over: MovieNightEffectiveResponses.project(event: event, response: $0), at: $0.respondedAt) }
        let answer = MovieNightEffectiveResponses.project(event: event, response: own)
        if answer.validity == .current && answer.decision == .declined { retireSource() }
        // An incomplete UI roster is not evidence of an unplanned evening.
        // Use the actual read basis, and never a temporarily empty refresh.
        if let owner, let basis = owner.memberBasis,
           !nights.isRefreshingFromCloud, !users.isRefreshingFromCloud,
           basis.groupID == origin.payload.groupID, users.currentGroupId == basis.groupID,
           basis.context == movies.ratingWriteContext, basis.activationID == users.groupActivationID,
           basis.sessionID == users.refreshSessionID,
           basis.runtimeID == owner.groups.discoveryTicket.runtimeID,
           basis.routingRevision == owner.groups.discoveryTicket.contextRevision,
           MovieNightEffectiveResponses.status(event: event, responses: responses,
               members: basis.memberIDs) != .scheduled { retireSource() }
    }

    private func retireSource() {
        sourceWasInvalidated = true
        isRetired = true
    }

    private func cleaned(_ value: String?) -> String? {
        let text = value?.trimmingCharacters(in: .whitespacesAndNewlines)
        return text?.isEmpty == false ? text : nil
    }

    private func observe() {
        observations.append(movies.$ratingGroupActivationID.removeDuplicates().dropFirst().sink { [weak self] _ in
            self?.retire()
        })
        observations.append(users.$selectedUser.map { $0?.id }.removeDuplicates().dropFirst().sink { [weak self] _ in
            self?.retireProfile()
        })
        observations.append(users.$groupActivationID.removeDuplicates().dropFirst().sink { [weak self] _ in
            self?.retireProfile()
        })
        observations.append(nights.$eventsByGroup.dropFirst().sink { [weak self] events in
            self?.inspect(events: events)
        })
        observations.append(nights.$responsesByGroup.dropFirst().sink { [weak self] values in
            self?.inspectResponses(values)
        })
        if let owner {
            let runtime = owner.groups.discoveryTicket.runtimeID
            observations.append(owner.groups.$discovery.dropFirst().sink { [weak self] value in
                if value.ticket.runtimeID != runtime { self?.isRetired = true }
            })
        }
    }
}

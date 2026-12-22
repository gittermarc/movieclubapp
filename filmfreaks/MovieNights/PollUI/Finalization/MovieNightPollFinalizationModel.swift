import Combine
import Foundation

/// A pending confirmation can be invalidated. An already attempted operation
/// instead owns its original immutable plan until its fate can be established.
@MainActor
final class MovieNightPollFinalizationModel: ObservableObject {
    let id = UUID()
    let nights: MovieNightStore
    let users: UserStore
    let identity: MovieNightPresentationIdentity
    let openingAuthority: MovieNightPlanningAuthority
    let makeAuthority: @MainActor () -> MovieNightPlanningAuthority?
    let now: @MainActor () -> Date
    private let perform: @MainActor (MovieNightPollFinalizationPlan, MovieNightPlanningAuthority) async -> MovieNightPollOutcome
    private let retire: @MainActor (MovieNightPollFinalizationPlan, MovieNightPlanningAuthority) async -> MovieNightPollOutcome
    @Published private(set) var read: MovieNightPollFinalizationRead
    @Published private(set) var selectedOptionID: UUID?
    @Published private(set) var submission: MovieNightPollFinalizationPlan?
    @Published private(set) var isResuming = false
    @Published private(set) var isSaving = false
    @Published private(set) var isRefreshing = false
    @Published private(set) var requiresReview = false
    @Published private(set) var permissionWasDenied = false
    @Published private(set) var outcome: MovieNightPollOutcome?
    @Published private(set) var message: String?
    private var observations: [AnyCancellable] = []

    init(poll: MovieNightPoll, authority: MovieNightPlanningAuthority, movies: MovieStore,
         nights: MovieNightStore, users: UserStore,
         makeAuthority: @escaping @MainActor () -> MovieNightPlanningAuthority?,
         now: @escaping @MainActor () -> Date = { Date() },
         perform: (@MainActor (MovieNightPollFinalizationPlan, MovieNightPlanningAuthority) async -> MovieNightPollOutcome)? = nil,
         retire: (@MainActor (MovieNightPollFinalizationPlan, MovieNightPlanningAuthority) async -> MovieNightPollOutcome)? = nil) {
        self.nights = nights
        self.users = users
        openingAuthority = authority
        self.makeAuthority = makeAuthority
        self.now = now
        self.perform = perform ?? { plan, authority in
            await nights.finalizePoll(plan, authority: authority, decisionClock: now)
        }
        self.retire = retire ?? { plan, authority in await nights.retirePollFinalization(plan, authority: authority) }
        identity = MovieNightPresentationIdentity(movies: movies, users: users, nights: nights)
        read = MovieNightPollFinalizationRead(poll: poll, ballots: nights.pollBallotsByGroup[poll.groupId] ?? [],
            users: users.users, actorID: authority.actorID, readAt: now())
        let local = nights.pollFinalizations.filter {
            !$0.isRetired && $0.groupID == poll.groupId && $0.pollID == poll.id && $0.plan.actorID == authority.actorID
        }
        if let plan = (try? poll.finalizationPlan()) ?? (local.count == 1 ? local.first?.plan : nil) {
            submission = plan
            selectedOptionID = plan.selectedOptionID
            isResuming = true
        }
        observeSources()
    }

    private func observeSources() {
        for publisher in [nights.objectWillChange, users.objectWillChange, identity.objectWillChange] {
            observations.append(publisher.sink { [weak self] _ in self?.objectWillChange.send() })
        }
        observations.append(nights.$pollBallotsByGroup.dropFirst().sink { [weak self] groups in
            guard let self, self.watchesRead, !self.read.matches(ballots: groups[self.baseline.groupId] ?? []) else { return }
            self.invalidateReview("Seit der angezeigten Übersicht haben sich die Antworten geändert.")
        })
        observations.append(nights.$pollsByGroup.dropFirst().sink { [weak self] groups in
            guard let self, self.watchesRead else { return }
            let matches = (groups[self.baseline.groupId] ?? []).filter { $0.id == self.baseline.id }
            if matches != [self.baseline] { self.invalidateReview("Die Abstimmung wurde inzwischen geändert.") }
        })
        observations.append(users.$users.dropFirst().sink { [weak self] members in
            guard let self, self.watchesRead, !self.read.matches(users: members) else { return }
            self.invalidateReview("Die Mitgliederliste hat sich geändert.")
        })
    }

    private var watchesRead: Bool { !isSaving && !isResuming && !requiresReview }

    private func invalidateReview(_ reason: String) {
        guard !isResuming else { return }
        submission = nil
        requiresReview = true
        message = reason
    }

    private func verifyRead() -> Bool {
        guard !isResuming else { return true }
        guard !requiresReview, latest == baseline, read.matches(users: users.users),
              read.matches(ballots: nights.pollBallotsByGroup[baseline.groupId] ?? []) else {
            if !requiresReview { invalidateReview("Die angezeigte Auswahl ist nicht mehr aktuell.") }
            return false
        }
        guard let option = selectedOption else { return false }
        guard option.startDate > now() else {
            invalidateReview("Der gewählte Termin ist inzwischen vergangen. Wähle nach der Aktualisierung einen künftigen Termin.")
            return false
        }
        return true
    }

    func select(_ optionID: UUID) {
        guard canSelect, let option = comparison?.content.options.first(where: { $0.id == optionID }),
              option.startDate > now(), let authority = makeAuthority(), matches(authority) else { return }
        selectedOptionID = optionID
        message = nil
    }

    func prepareConfirmation() -> Bool {
        guard !isSaving, !isRefreshing, verifyRead(), canConfirm,
              let selectedOptionID, let actor = users.selectedUser,
              let authority = makeAuthority(), matches(authority) else { return false }
        if submission != nil { return true }
        do {
            let plan = try nights.preparePollFinalization(poll: baseline, optionID: selectedOptionID,
                authority: authority, memberIDs: users.users.map(\.id), actorName: actor.name, now: now())
            guard read.matches(plan: plan) else {
                invalidateReview("Der gespeicherte Stand hat sich geändert.")
                return false
            }
            submission = plan
            isResuming = submissionRecord != nil
            message = nil
            return true
        } catch { message = error.localizedDescription; return false }
    }

    func cancelConfirmation() {
        guard !isSaving, !isResuming, submissionRecord == nil else { return }
        submission = nil
    }

    func retireSelection() async {
        guard canRetire, let plan = submission, !Task.isCancelled else { return }
        guard let authority = makeAuthority(), matches(authority) else {
            message = MovieNightPollOutcome.invalidContext.message
            return
        }
        isSaving = true
        defer { isSaving = false }
        let result = await retire(plan, authority)
        guard matches(authority), !Task.isCancelled else { return }
        outcome = result
        message = result.message
        switch result {
        case .confirmed(let id) where id == plan.operationID:
            submission = nil
            selectedOptionID = nil
            isResuming = false
            outcome = nil
            requiresReview = true
            message = "Die noch nicht verbindlich angenommene Auswahl wurde verworfen. Prüfe den Stimmenstand vor einer neuen Wahl."
        case .permissionDenied: permissionWasDenied = true
        default: break
        }
    }

    func save(confirmedOperationID: UUID? = nil) async {
        guard !isSaving, !isRefreshing, !Task.isCancelled, let plan = submission,
              confirmedOperationID == nil || confirmedOperationID == plan.operationID,
              verifyRead(), canConfirm else { return }
        guard let authority = makeAuthority(), matches(authority) else {
            invalidateReview(MovieNightPollOutcome.invalidContext.message)
            return
        }
        isSaving = true
        defer { isSaving = false }
        isResuming = true
        let result = await perform(plan, authority)
        guard isCurrent, authority.contextIsCurrent, !Task.isCancelled else { return }
        if !authority.isCurrent {
            // A changed vote can retire the operation's source while the
            // original editor remains authorized to review a newer read.
            guard case .conflict = result else { return }
        }
        outcome = result
        message = result.message
        switch result {
        case .permissionDenied: permissionWasDenied = true
        case .conflict:
            if submissionRecord == nil, (try? latest?.finalizationPlan()) == nil {
                isResuming = false
                invalidateReview(result.message)
            }
        case .unchanged, .acceptedPendingSync, .confirmed, .invalidContext, .storageFailure: break
        }
    }

    func refresh(_ action: AppRefreshAction?) async {
        guard canRefresh, !Task.isCancelled, let authority = makeAuthority(), matches(authority) else { return }
        guard let action else {
            message = "Der gemeinsame Gruppenabruf ist hier nicht verfügbar. Öffne die Abstimmung nach dem Synchronisieren erneut."
            return
        }
        isRefreshing = true
        defer { isRefreshing = false }
        let result = await action(.pullToRefresh, identity.context)
        guard matches(authority), !Task.isCancelled else { return }
        guard result.context == identity.context, result.isSuccessful, let latest, latest.issue == nil,
              (try? latest.status()) == .open, !sourceBlocked,
              !nights.pollFinalizations.contains(where: {
                  !$0.isRetired && $0.groupID == latest.groupId && $0.pollID == latest.id
              }) else {
            invalidateReview("Der aktuelle Stimmenstand konnte nicht vollständig gelesen werden. Synchronisiere und prüfe ihn erneut.")
            return
        }
        let next = MovieNightPollFinalizationRead(poll: latest,
            ballots: nights.pollBallotsByGroup[latest.groupId] ?? [], users: users.users,
            actorID: openingAuthority.actorID, readAt: now())
        guard next.comparison?.evaluation != nil else {
            invalidateReview(MovieNightPollError.unreadable.localizedDescription)
            return
        }
        read = next
        if let selectedOption, selectedOption.startDate <= next.readAt { selectedOptionID = nil }
        outcome = nil
        requiresReview = false
        message = "Der neue Stimmenstand ist sichtbar. Prüfe die Reihenfolge, offene Antworten und deine Auswahl."
    }
}

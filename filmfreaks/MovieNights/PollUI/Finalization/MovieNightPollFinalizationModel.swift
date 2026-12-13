import Combine
import Foundation

/// The displayed read is a deliberate snapshot. A later ballot never silently
/// changes a confirmation; the user must explicitly review a fresh read.
@MainActor
final class MovieNightPollFinalizationModel: ObservableObject {
    let id = UUID()
    let nights: MovieNightStore
    let users: UserStore
    let identity: MovieNightPresentationIdentity
    let makeAuthority: @MainActor () -> MovieNightPlanningAuthority
    let now: @MainActor () -> Date
    private let actorID: UUID?
    private let profileActivationID: UUID
    private let perform: @MainActor (MovieNightPollFinalizationPlan, MovieNightPlanningAuthority) async -> MovieNightPollOutcome
    private let retire: @MainActor (MovieNightPollFinalizationPlan, MovieNightPlanningAuthority) async -> MovieNightPollOutcome
    @Published private(set) var baseline: MovieNightPoll
    @Published private(set) var comparison: MovieNightPollComparison?
    @Published private(set) var readAt: Date
    @Published private(set) var selectedOptionID: UUID?
    @Published private(set) var submission: MovieNightPollFinalizationPlan?
    @Published private(set) var isSaving = false
    @Published private(set) var isRefreshing = false
    @Published private(set) var requiresReview = false
    @Published private(set) var permissionWasDenied = false
    @Published private(set) var outcome: MovieNightPollOutcome?
    @Published private(set) var message: String?
    private var observations: [AnyCancellable] = []

    init(poll: MovieNightPoll, authority: MovieNightPlanningAuthority, movies: MovieStore,
         nights: MovieNightStore, users: UserStore,
         makeAuthority: @escaping @MainActor () -> MovieNightPlanningAuthority,
         now: @escaping @MainActor () -> Date = { Date() },
         perform: (@MainActor (MovieNightPollFinalizationPlan, MovieNightPlanningAuthority) async -> MovieNightPollOutcome)? = nil,
         retire: (@MainActor (MovieNightPollFinalizationPlan, MovieNightPlanningAuthority) async -> MovieNightPollOutcome)? = nil) {
        baseline = poll
        self.nights = nights
        self.users = users
        self.makeAuthority = makeAuthority
        self.now = now
        self.perform = perform ?? { plan, authority in await nights.finalizePoll(plan, authority: authority, now: now()) }
        self.retire = retire ?? { plan, authority in await nights.retirePollFinalization(plan, authority: authority) }
        identity = MovieNightPresentationIdentity(movies: movies, users: users, nights: nights)
        actorID = authority.actorID
        profileActivationID = authority.profileActivationID
        readAt = now()
        comparison = try? MovieNightPollComparison(poll: poll,
            ballots: nights.pollBallotsByGroup[poll.groupId] ?? [], members: users.users, ownID: actorID)
        let localPlans = nights.pollFinalizations.filter {
            !$0.isRetired && $0.groupID == poll.groupId && $0.pollID == poll.id && $0.plan.actorID == authority.actorID
        }.map(\.plan)
        let resumed = (try? poll.finalizationPlan()) ?? (localPlans.count == 1 ? localPlans.first : nil)
        if let resumed {
            submission = resumed
            selectedOptionID = resumed.selectedOptionID
        }
        for publisher in [nights.objectWillChange, users.objectWillChange, identity.objectWillChange] {
            observations.append(publisher.sink { [weak self] _ in self?.objectWillChange.send() })
        }
    }

    var isCurrent: Bool {
        identity.isCurrent && users.currentGroupId == baseline.groupId &&
            users.groupActivationID == profileActivationID && users.selectedUser?.id == actorID
    }
    var latest: MovieNightPoll? {
        let matches = (nights.pollsByGroup[baseline.groupId] ?? []).filter { $0.id == baseline.id }
        return matches.count == 1 ? matches.first : nil
    }
    var selectedOption: MovieNightPollDateOption? {
        comparison?.content.options.first { $0.id == selectedOptionID }
    }
    var isComplete: Bool {
        guard let latest else { return false }
        return (try? latest.status()) == .resolved
    }
    var protectsDismissal: Bool { isSaving || isRefreshing || (!isComplete && (selectedOptionID != nil || submission != nil)) }
    var canSelect: Bool { availabilityIssue == nil && !requiresReview && !isSaving && !isRefreshing && submission == nil }
    var canRetire: Bool {
        guard isCurrent, !permissionWasDenied, !isSaving, !isRefreshing,
              let record = submissionRecord, !record.isRetired, record.phase == .intent,
              let latest, (try? latest.status()) == .open else { return false }
        return true
    }
    var canConfirm: Bool {
        guard !isSaving, !isRefreshing, isCurrent, !permissionWasDenied, !isComplete else { return false }
        if submission != nil { return true }
        return canSelect && !requiresReview && selectedOption.map { $0.startDate > now() } == true
    }
    var availabilityIssue: String? {
        guard isCurrent else { return "Gruppe oder Profil wurde geändert. Öffne die Abstimmung erneut. Angenommene Arbeit bleibt erhalten." }
        guard !permissionWasDenied else { return "Der Schreibzugang wurde abgelehnt. Prüfe die Gruppenrechte und öffne die Abstimmung erneut." }
        guard actorID == baseline.creatorID else { return "Nur das aktuelle erstellende Mitglied darf einen Termin festlegen." }
        guard let latest else { return "Die Abstimmung ist nicht mehr verfügbar. Eine Übernahme wird nicht neu angelegt." }
        if submission != nil { return latest.issue }
        guard latest.issue == nil, (try? latest.status()) == .open else { return "Die Abstimmung ist bereits beendet oder mit dieser Version nicht bearbeitbar." }
        if latest != baseline { return "Die Abstimmung wurde geändert. Lade den Stimmenstand neu und prüfe ihn ausdrücklich." }
        return nil
    }

    func select(_ optionID: UUID) {
        guard canSelect, let option = comparison?.content.options.first(where: { $0.id == optionID }),
              option.startDate > now() else { return }
        selectedOptionID = optionID
        message = nil
    }

    func prepareConfirmation() -> Bool {
        guard canConfirm else { return false }
        if submission != nil { return true }
        guard let selectedOptionID else { return false }
        do {
            let authority = makeAuthority()
            guard matches(authority), let actor = users.selectedUser else { return false }
            let plan = try nights.preparePollFinalization(poll: baseline, optionID: selectedOptionID,
                authority: authority, memberIDs: users.users.map(\.id), actorName: actor.name, now: now())
            // The exact last reviewed ballot revisions must be the confirmation
            // source. A newly arrived vote requires an explicit new review.
            guard plan.evaluation == comparison?.evaluation else {
                requiresReview = true
                message = "Seit der angezeigten Übersicht sind neue Antworten eingegangen. Lade den Stimmenstand neu und prüfe die Auswahl erneut."
                return false
            }
            submission = plan
            return true
        } catch { message = error.localizedDescription; return false }
    }

    func cancelConfirmation() {
        guard !isSaving, outcome == nil, (try? baseline.status()) == .open,
              submissionRecord == nil else { return }
        submission = nil
    }

    func retireSelection() async {
        guard canRetire, let plan = submission else { return }
        let authority = makeAuthority()
        guard matches(authority) else { message = MovieNightPollOutcome.invalidContext.message; return }
        isSaving = true
        defer { isSaving = false }
        let result = await retire(plan, authority)
        guard isCurrent, !Task.isCancelled else { return }
        outcome = result
        message = result.message
        switch result {
        case .confirmed:
            submission = nil
            selectedOptionID = nil
            outcome = nil
            requiresReview = true
            message = "Die noch nicht verbindlich angenommene Auswahl wurde verworfen. Lade den Stimmenstand neu und prüfe ihn, bevor du wieder ausdrücklich einen Termin wählst."
        case .permissionDenied: permissionWasDenied = true
        case .unchanged, .acceptedPendingSync, .conflict, .invalidContext, .storageFailure: break
        }
    }

    func save() async {
        guard canConfirm, let plan = submission else { return }
        let authority = makeAuthority()
        guard matches(authority) else { message = MovieNightPollOutcome.invalidContext.message; return }
        isSaving = true
        defer { isSaving = false }
        let result = await perform(plan, authority)
        guard isCurrent, !Task.isCancelled else { return }
        outcome = result
        message = result.message
        switch result {
        case .permissionDenied: permissionWasDenied = true
        case .conflict: requiresReview = true
        case .unchanged, .acceptedPendingSync, .confirmed, .invalidContext, .storageFailure: break
        }
    }

    func refresh(_ action: AppRefreshAction?) async {
        guard isCurrent, !isSaving, !isRefreshing, submission == nil else { return }
        guard let action else { message = "Der gemeinsame Gruppenabruf ist hier nicht verfügbar. Öffne die Abstimmung nach dem Synchronisieren erneut."; return }
        isRefreshing = true
        defer { isRefreshing = false }
        let result = await action(.pullToRefresh, identity.context)
        guard isCurrent, !Task.isCancelled else { return }
        guard result.isSuccessful, let latest, latest.issue == nil, (try? latest.status()) == .open else {
            message = "Der aktuelle Stimmenstand konnte nicht vollständig gelesen werden. Zum Festlegen synchronisieren und erneut versuchen."
            return
        }
        baseline = latest
        readAt = now()
        comparison = try? MovieNightPollComparison(poll: latest,
            ballots: nights.pollBallotsByGroup[latest.groupId] ?? [], members: users.users, ownID: actorID)
        requiresReview = false
        message = "Der neu gelesene Stimmenstand ist angezeigt. Prüfe Rangfolge, offene Antworten und deinen gewählten Termin."
    }

    private func matches(_ authority: MovieNightPlanningAuthority) -> Bool {
        isCurrent && authority.isCurrent && authority.context == identity.context &&
            authority.profileActivationID == profileActivationID && authority.actorID == actorID
    }

    private var submissionRecord: MovieNightPollFinalizationRecord? {
        guard let submission else { return nil }
        let matches = nights.pollFinalizations.filter { $0.plan == submission && !$0.isRetired }
        return matches.count == 1 ? matches.first : nil
    }
}

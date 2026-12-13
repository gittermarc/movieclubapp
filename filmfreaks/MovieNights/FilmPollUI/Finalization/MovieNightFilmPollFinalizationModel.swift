import Combine
import Foundation

/// A reviewed input snapshot and an optional durable submission. Spinning is
/// purely presentation state; only the shared finalization boundary can write.
@MainActor
final class MovieNightFilmPollFinalizationModel: ObservableObject {
    let id = UUID()
    let nights: MovieNightStore
    let movies: MovieStore
    let users: UserStore
    let authority: MovieNightPlanningAuthority
    let identity: MovieNightPresentationIdentity
    let makeAuthority: @MainActor () -> MovieNightPlanningAuthority?
    let now: @MainActor () -> Date
    @Published private(set) var baseline: MovieNightPoll
    @Published private(set) var comparison: MovieNightFilmPollComparison?
    @Published private(set) var reviewedEvent: MovieNightEvent?
    @Published private(set) var selectedOptionID: UUID?
    @Published private(set) var method: MovieNightFilmPollSelectionMethod?
    @Published private(set) var submission: MovieNightPollFinalizationPlan?
    @Published private(set) var isSaving = false
    @Published private(set) var isRefreshing = false
    @Published private(set) var requiresReview = false
    @Published private(set) var permissionWasDenied = false
    @Published private(set) var message: String?
    @Published private(set) var outcome: MovieNightPollOutcome?
    @Published var displayCandidates: [MovieRouletteCandidate] = []
    @Published var activeDisplayIndex = 0
    @Published var winningCandidate: MovieRouletteCandidate?
    @Published var isSpinning = false
    var inputGeneration = UUID()
    var spinTask: Task<Void, Never>?
    private(set) var reapplyBaseline: MovieNightEvent?
    private var observations: [AnyCancellable] = []

    init(poll: MovieNightPoll, authority: MovieNightPlanningAuthority, movies: MovieStore,
         nights: MovieNightStore, users: UserStore,
         makeAuthority: @escaping @MainActor () -> MovieNightPlanningAuthority?,
         now: @escaping @MainActor () -> Date = { .now }) {
        baseline = poll
        self.authority = authority; self.movies = movies; self.nights = nights; self.users = users
        self.makeAuthority = makeAuthority; self.now = now
        identity = MovieNightPresentationIdentity(movies: movies, users: users, nights: nights)
        let local = nights.pollFinalizations.filter {
            !$0.isRetired && $0.groupID == poll.groupId && $0.pollID == poll.id
        }
        submission = (try? poll.finalizationPlan()) ?? (local.count == 1 ? local.first?.plan : nil)
        if let submission, submission.isFilm {
            selectedOptionID = submission.selectedOptionID
            method = submission.filmDecision?.method
        } else { submission = nil }
        reviewLatest()
        observations.append(nights.$pollsByGroup.removeDuplicates().dropFirst().sink { [weak self] _ in self?.invalidateInput() })
        observations.append(nights.$pollBallotsByGroup.removeDuplicates().dropFirst().sink { [weak self] _ in self?.invalidateInput() })
        observations.append(nights.$eventsByGroup.removeDuplicates().dropFirst().sink { [weak self] _ in self?.invalidateInput() })
        observations.append(movies.$backlogMovies.dropFirst().sink { [weak self] _ in self?.invalidateInput() })
        observations.append(movies.$movies.dropFirst().sink { [weak self] _ in self?.invalidateInput() })
        // Redrawing the view is not input invalidation. Retire the actual spin
        // synchronously on each membership change, including a change back to
        // the same IDs, without treating reordered/renamed members as new input.
        observations.append(users.$users.map { members in Set(members.map(\.id)) }
            .removeDuplicates().dropFirst().sink { [weak self] _ in self?.invalidateInput() })
        for publisher in [nights.objectWillChange, users.objectWillChange, movies.objectWillChange, identity.objectWillChange] {
            observations.append(publisher.sink { [weak self] _ in self?.objectWillChange.send() })
        }
    }

    var isCurrent: Bool {
        authority.isCurrent && identity.isCurrent && users.currentGroupId == baseline.groupId &&
            users.groupActivationID == authority.profileActivationID && users.selectedUser?.id == authority.actorID
    }
    var latest: MovieNightPoll? {
        let values = (nights.pollsByGroup[baseline.groupId] ?? []).filter { $0.id == baseline.id }
        return values.count == 1 ? values.first : nil
    }
    var currentEvent: MovieNightEvent? {
        guard let eventID = try? baseline.filmContent().eventID else { return nil }
        let values = nights.events(for: baseline.groupId).filter { $0.id == eventID }
        return values.count == 1 ? values.first : nil
    }
    var candidates: MovieNightFilmPollCandidates {
        .init(groupID: baseline.groupId, backlogMovies: movies.backlogMovies, watchedMovies: movies.movies)
    }
    var selectedMovie: MovieNightMovieRef? {
        submission?.filmDecision?.selectedMovie ?? comparison?.content.options.first { $0.id == selectedOptionID }?.movieRef
    }
    var issue: String? {
        guard isCurrent else { return "Gruppe oder Profil ist nicht mehr aktuell. Öffne die Abstimmung erneut." }
        guard !permissionWasDenied else { return "Der Schreibzugang wurde abgelehnt. Prüfe die Gruppenrechte und öffne die Abstimmung erneut." }
        guard let event = currentEvent, event.proposerUserId == authority.actorID else {
            return "Nur das aktuelle vorschlagende Mitglied dieses vorhandenen Filmabends darf die Filmwahl übernehmen."
        }
        guard event.status != .cancelled, event.completionPayload == nil,
              event.planningIssue == nil, event.schedulingIssue == nil else {
            return "Der Zielabend ist abgesagt, abgeschlossen oder nicht sicher lesbar. Das Ergebnis bleibt als Historie erhalten."
        }
        guard nights.completionPermits.isEmpty else { return "Für diesen Abend läuft bereits ein Abschluss." }
        guard !nights.planningBusy.contains(MovieNightEventQueueKey(groupId: baseline.groupId, eventId: event.id)) else {
            return "Eine andere Änderung des Filmabends wird gerade gespeichert. Prüfe den Stand anschließend erneut."
        }
        do {
            if try (nights.filmFinalizationIsBlocked ?? nights.planningIsBlocked)?(baseline.groupId, event.id) == true { return "Für diesen Abend läuft bereits ein Abschluss." }
        } catch { return "Der Abschlussstand konnte nicht sicher gelesen werden." }
        if submission == nil {
            guard let latest, latest == baseline, (try? latest.status()) == .open else {
                return "Die Abstimmung wurde geändert oder beendet. Prüfe den aktuellen Stand."
            }
            if requiresReview { return "Der Stimmenstand, Zielabend oder Kandidatenbestand wurde geändert. Prüfe die Auswahl erneut." }
        }
        return nil
    }
    var canSelect: Bool { issue == nil && submission == nil && !isSaving && !isRefreshing && !isSpinning }
    var canConfirm: Bool {
        !isSaving && !isRefreshing && !isSpinning && issue == nil &&
            (submission != nil || (selectedOptionID != nil && method != nil && inputStillMatches))
    }
    var protectsDismissal: Bool {
        isSaving || isRefreshing || isSpinning || (!isResolved && (selectedOptionID != nil || submission != nil))
    }
    var isResolved: Bool { (try? latest?.status()) == .resolved }
    var canRetire: Bool {
        guard isCurrent, !isSaving, !isRefreshing, !isSpinning, let submission,
              (try? latest?.status()) == .open else { return false }
        return nights.pollFinalizations.contains { !$0.isRetired && $0.plan == submission && $0.phase == .intent }
    }

    func reviewLatest() {
        guard !isSaving, !isRefreshing, submission == nil, isCurrent,
              let poll = latest, (try? poll.status()) == .open else { return }
        baseline = poll
        reviewedEvent = currentEvent
        comparison = try? MovieNightFilmPollComparison(poll: poll,
            ballots: nights.pollBallotsByGroup[poll.groupId] ?? [], members: users.users,
            ownID: authority.actorID, candidates: candidates)
        requiresReview = false; selectedOptionID = nil; method = nil; message = nil
        resetSpin()
        if let evaluation = comparison?.evaluation,
           let first = evaluation.options.first(where: { $0.isSelectable }), first.votes > 0,
           evaluation.leadingSelectableOptionIDs.count == 1 {
            selectedOptionID = first.option.id; method = .leader
        }
    }

    func prepareConfirmation() -> Bool {
        guard canConfirm else { return false }
        if submission != nil { return true }
        guard inputStillMatches, let optionID = selectedOptionID, let method,
              let fresh = matchingAuthority(), let actor = users.selectedUser else { return false }
        do {
            let plan = try nights.prepareFilmPollFinalization(poll: baseline, optionID: optionID,
                method: method, authority: fresh, memberIDs: users.users.map(\.id), actorName: actor.name,
                movies: movies, now: now())
            guard plan.filmDecision?.evaluation == comparison?.evaluation,
                  plan.filmDecision?.eventBaseline == reviewedEvent else { invalidateInput(); return false }
            submission = plan
            return true
        } catch { message = error.localizedDescription; return false }
    }

    func cancelConfirmation() {
        guard !isSaving, outcome == nil, let submission,
              !nights.pollFinalizations.contains(where: { !$0.isRetired && $0.plan == submission }) else { return }
        self.submission = nil
    }

    func save() async {
        guard canConfirm, let submission, let fresh = matchingAuthority() else { return }
        isSaving = true
        defer { isSaving = false }
        let result = await nights.finalizePoll(submission, authority: fresh, now: now())
        guard isCurrent, !Task.isCancelled else { return }
        receive(result)
    }

    func prepareReapplication() -> Bool {
        guard !isSaving, !isRefreshing, !isSpinning, issue == nil,
              (try? latest?.status()) == .claimed,
              let plan = submission, plan.isFilm, let event = currentEvent,
              (try? plan.hasAppliedProof(event)) == false,
              let selectedMovie = plan.filmDecision?.selectedMovie,
              candidates.availability(movieID: selectedMovie.movieId) == .available else { return false }
        reapplyBaseline = event
        return true
    }

    func reapply() async {
        guard let submission, let baseline = reapplyBaseline, let fresh = matchingAuthority(),
              issue == nil, !isSaving else { return }
        isSaving = true
        defer { isSaving = false }
        let result = await nights.reapplyFilmPollFinalization(submission, baseline: baseline, authority: fresh)
        guard isCurrent, !Task.isCancelled else { return }
        receive(result)
        reapplyBaseline = nil
    }

    func retireSelection() async {
        guard canRetire, let plan = submission, let fresh = matchingAuthority() else { return }
        isSaving = true
        let result = await nights.retirePollFinalization(plan, authority: fresh)
        isSaving = false
        guard isCurrent, !Task.isCancelled else { return }
        receive(result)
        if case .confirmed = result {
            submission = nil; selectedOptionID = nil; method = nil
            requiresReview = true
            message = "Die noch nicht beanspruchte Auswahl wurde verworfen. Prüfe den aktuellen Stimmenstand ausdrücklich, bevor du neu entscheidest."
        }
    }

    func refresh(_ action: AppRefreshAction?) async {
        guard submission == nil, !isSaving, !isRefreshing, isCurrent, let action else { return }
        isRefreshing = true
        let result = await action(.pullToRefresh, identity.context)
        isRefreshing = false
        guard isCurrent, !Task.isCancelled else { return }
        guard result.isSuccessful else { message = "Der Gruppenstand konnte nicht vollständig gelesen werden. Bitte erneut synchronisieren."; return }
        reviewLatest()
    }

    var inputStillMatches: Bool {
        guard latest == baseline, currentEvent == reviewedEvent, let comparison,
              let actual = try? MovieNightFilmPollComparison(poll: baseline,
                ballots: nights.pollBallotsByGroup[baseline.groupId] ?? [], members: users.users,
                ownID: authority.actorID, candidates: candidates) else { return false }
        return actual.evaluation == comparison.evaluation
    }
    func invalidateInput() {
        guard submission == nil else { return }
        inputGeneration = UUID(); resetSpin(); requiresReview = true
        selectedOptionID = nil; method = nil
        message = "Die Entscheidungsgrundlage hat sich geändert. Prüfe den aktuellen Stand ausdrücklich; ein altes Los wird nicht übernommen."
    }
    func setSelection(optionID: UUID, method: MovieNightFilmPollSelectionMethod) {
        selectedOptionID = optionID; self.method = method; message = nil
    }
    private func matchingAuthority() -> MovieNightPlanningAuthority? {
        guard isCurrent, let fresh = makeAuthority(), fresh.isCurrent,
              fresh.context == authority.context, fresh.actorID == authority.actorID,
              fresh.profileActivationID == authority.profileActivationID else { return nil }
        return fresh
    }
    private func receive(_ result: MovieNightPollOutcome) {
        outcome = result; message = result.message
        if case .permissionDenied = result { permissionWasDenied = true }
    }
}

import Combine
import Foundation

/// Only local form state lives here. The shared store owns every durable ballot.
@MainActor
final class MovieNightFilmPollBallotModel: ObservableObject {
    let id = UUID()
    let authority: MovieNightPlanningAuthority?
    let makeAuthority: @MainActor () -> MovieNightPlanningAuthority?
    let nights: MovieNightStore
    let users: UserStore
    let movies: MovieStore
    let now: @MainActor () -> Date
    let perform: @MainActor (MovieNightPollCommand, MovieNightPlanningAuthority) async -> MovieNightPollOutcome
    @Published private(set) var pollBaseline: MovieNightPoll
    @Published private(set) var ballotBaseline: MovieNightPollBallot?
    @Published private(set) var favoriteOptionIDs: Set<UUID> = []
    @Published private(set) var intendedState: MovieNightFilmPollBallotState?
    @Published private(set) var requiresReview = false
    @Published private(set) var isSaving = false
    @Published private(set) var message: String?
    @Published private(set) var outcome: MovieNightPollOutcome?
    @Published private(set) var permissionWasDenied = false
    @Published private(set) var sessionWasInvalidated = false
    @Published private(set) var targetWasRetired = false
    private(set) var submission: MovieNightPollCommand?
    private var observations: [AnyCancellable] = []

    init(poll: MovieNightPoll, authority: MovieNightPlanningAuthority?,
         makeAuthority: @escaping @MainActor () -> MovieNightPlanningAuthority?,
         nights: MovieNightStore, users: UserStore, movies: MovieStore,
         now: @escaping @MainActor () -> Date = { Date() },
         perform: (@MainActor (MovieNightPollCommand, MovieNightPlanningAuthority) async -> MovieNightPollOutcome)? = nil) {
        pollBaseline = poll
        self.authority = authority
        self.makeAuthority = makeAuthority
        self.nights = nights
        self.users = users
        self.movies = movies
        self.now = now
        self.perform = perform ?? { command, authority in
            await nights.performPoll(command, authority: authority, now: now())
        }
        let own = Self.ownBallots(poll: poll, memberID: authority?.actorID,
            ballots: nights.pollBallotsByGroup[poll.groupId] ?? [])
        ballotBaseline = own.count == 1 ? own.first : nil
        if let content = try? ballotBaseline?.filmContent(for: poll) {
            favoriteOptionIDs = Set(content.favoriteOptionIDs)
            intendedState = content.state
        }
        requiresReview = own.count > 1 || (ballotBaseline != nil && (try? ballotBaseline?.filmContent(for: poll)) == nil)
        observations.append(nights.$pollsByGroup.dropFirst().sink { [weak self] groups in
            guard let self, !self.isSaving else { return }
            let matches = (groups[poll.groupId] ?? []).filter { $0.id == poll.id }
            if matches.count != 1 || (try? matches.first?.acceptsBallotBaseline(self.pollBaseline)) != true {
                self.requiresReview = true
            }
        })
        observations.append(nights.$pollBallotsByGroup.dropFirst().sink { [weak self] groups in
            guard let self, !self.isSaving else { return }
            let own = Self.ownBallots(poll: self.pollBaseline, memberID: self.authority?.actorID,
                ballots: groups[poll.groupId] ?? [])
            if own.count > 1 || own.first != self.ballotBaseline { self.requiresReview = true }
        })
        observations.append(nights.$eventsByGroup.dropFirst().sink { [weak self] groups in
            guard let self, let eventID = try? self.pollBaseline.filmContent().eventID else { return }
            let matches = (groups[poll.groupId] ?? []).filter { $0.id == eventID }
            if matches.count != 1 || (try? MovieNightFilmPollEventEligibility.validate(self.pollBaseline,
                event: matches.first, actorID: self.authority?.actorID ?? poll.creatorID, creating: false)) == nil {
                self.targetWasRetired = true
            }
        })
        for publisher in [nights.objectWillChange, users.objectWillChange, movies.objectWillChange] {
            observations.append(publisher.sink { [weak self] _ in self?.objectWillChange.send() })
        }
    }

    var currentPoll: MovieNightPoll? {
        let matches = (nights.pollsByGroup[pollBaseline.groupId] ?? []).filter { $0.id == pollBaseline.id }
        return matches.count == 1 ? matches.first : nil
    }
    var candidates: MovieNightFilmPollCandidates {
        .init(groupID: pollBaseline.groupId, backlogMovies: movies.backlogMovies, watchedMovies: movies.movies)
    }
    var currentEvent: MovieNightEvent? {
        guard let eventID = try? pollBaseline.filmContent().eventID else { return nil }
        let matches = nights.events(for: pollBaseline.groupId).filter { $0.id == eventID }
        return matches.count == 1 ? matches.first : nil
    }
    var isCurrent: Bool {
        !sessionWasInvalidated && authority?.isCurrent == true && users.currentGroupId == pollBaseline.groupId
    }
    var hasChanges: Bool { intendedState != baselineContent?.state || favoriteOptionIDs != Set(baselineContent?.favoriteOptionIDs ?? []) }
    var needsStorageRetry: Bool {
        guard submission != nil, let outcome else { return false }
        if case .storageFailure = outcome { return true }
        return false
    }
    var isProtected: Bool { isSaving || hasChanges || needsStorageRetry }
    var canEdit: Bool { currentIssue == nil && !isSaving && !needsStorageRetry }
    var canSave: Bool {
        isCurrent && !permissionWasDenied && !isSaving && (needsStorageRetry ||
            (hasChanges && intendedState != nil && !requiresReview && currentIssue == nil && selectedCandidatesIssue == nil))
    }
    var canWithdraw: Bool {
        canEdit && !requiresReview && baselineContent?.state == .submitted
    }
    var selectedCandidatesIssue: String? {
        guard intendedState == .submitted, let content = try? pollBaseline.filmContent() else { return nil }
        let unavailable = content.options.contains {
            favoriteOptionIDs.contains($0.id) && candidates.availability(movieID: $0.movieRef.movieId) != .available
        }
        return unavailable ? "Ein gewählter Favorit ist nicht mehr verfügbar. Entferne ihn vor dem Speichern aus deiner Auswahl. Seine bisherigen Stimmen bleiben erhalten." : nil
    }
    var currentIssue: String? {
        guard !permissionWasDenied else { return "Der Schreibzugang wurde abgelehnt. Öffne die Abstimmung nach erneuter Zugangsprüfung. Deine Eingaben bleiben erhalten." }
        guard isCurrent else { return "Gruppe, Profil oder Schreibzugang hat sich geändert. Öffne die Abstimmung erneut. Deine Eingaben bleiben sichtbar." }
        guard let poll = currentPoll else { return "Diese Abstimmung wurde entfernt. Deine Eingaben bleiben sichtbar." }
        guard poll.issue == nil, (try? poll.validate()) != nil, (try? poll.status()) == .open else {
            return "Diese Abstimmung ist beendet oder nicht lesbar. Die Historie bleibt sichtbar."
        }
        guard !targetWasRetired, let event = currentEvent,
              (try? MovieNightFilmPollEventEligibility.validate(poll, event: event,
                actorID: authority?.actorID ?? poll.creatorID, creating: false)) != nil else {
            return "Der Zielabend wurde entfernt, abgesagt oder abgeschlossen. Neue Stimmen sind gesperrt; die bisherigen Antworten bleiben lesbar."
        }
        guard nights.completionPermits.isEmpty else {
            return "Für diesen Abend läuft bereits ein Abschluss. Neue Stimmen sind gesperrt."
        }
        do {
            if try nights.planningIsBlocked?(poll.groupId, event.id) == true {
                return "Für diesen Abend läuft bereits ein Abschluss. Neue Stimmen sind gesperrt."
            }
        } catch { return "Der aktuelle Abschlussstand konnte nicht sicher gelesen werden. Neue Stimmen sind vorerst gesperrt." }
        if nights.pollStoredIssues.contains(where: { $0.blocks(groupID: poll.groupId, pollID: poll.id) }) {
            return MovieNightPollError.unreadable.localizedDescription
        }
        let own = Self.ownBallots(poll: poll, memberID: authority?.actorID,
            ballots: nights.pollBallotsByGroup[poll.groupId] ?? [])
        if own.count > 1 || own.contains(where: { (try? $0.filmContent(for: poll)) == nil }) {
            return "Deine gespeicherte Antwort ist mehrdeutig oder nicht lesbar. Sie bleibt geschützt und wird nicht überschrieben."
        }
        return nil
    }

    private var baselineContent: MovieNightFilmPollBallotContent? { try? ballotBaseline?.filmContent(for: pollBaseline) }

    func toggleFavorite(_ optionID: UUID) {
        guard canEdit, let option = try? pollBaseline.filmContent().options.first(where: { $0.id == optionID }),
              favoriteOptionIDs.contains(optionID) || candidates.availability(movieID: option.movieRef.movieId) == .available else { return }
        if favoriteOptionIDs.contains(optionID) { favoriteOptionIDs.remove(optionID) }
        else { favoriteOptionIDs.insert(optionID) }
        intendedState = .submitted
        outcome = nil; message = nil
    }

    func chooseNoFavorites() {
        guard canEdit else { return }
        favoriteOptionIDs = []; intendedState = .submitted
        outcome = nil; message = nil
    }

    /// Explicit review changes the CAS baseline while retaining the entire local set.
    func reviewLatest() {
        guard isCurrent, !isSaving, !needsStorageRetry, currentIssue == nil, let latest = currentPoll,
              (try? latest.acceptsBallotBaseline(pollBaseline)) == true else { return }
        let own = Self.ownBallots(poll: latest, memberID: authority?.actorID,
            ballots: nights.pollBallotsByGroup[latest.groupId] ?? [])
        guard own.count <= 1 else { return }
        pollBaseline = latest; ballotBaseline = own.first; requiresReview = false
        submission = nil; outcome = nil
        message = "Der angezeigte aktuelle Stand ist jetzt die Ausgangslage. Deine eigenen Eingaben bleiben erhalten. Prüfe sie und speichere ausdrücklich erneut."
    }

    func discardLocalChanges() {
        guard !isSaving else { return }
        favoriteOptionIDs = Set(baselineContent?.favoriteOptionIDs ?? [])
        intendedState = baselineContent?.state
        submission = nil; outcome = nil; message = nil
    }

    func withdraw() async -> MovieNightPollOutcome? {
        guard canWithdraw else { return nil }
        favoriteOptionIDs = []; intendedState = .withdrawn
        return await save()
    }

    func save() async -> MovieNightPollOutcome? {
        guard canSave, let memberID = authority?.actorID else { return nil }
        isSaving = true
        defer { isSaving = false }
        do {
            let command: MovieNightPollCommand
            if let submission { command = submission }
            else if intendedState == .withdrawn {
                command = try .withdrawFilmFavorites(poll: pollBaseline, baseline: ballotBaseline, memberID: memberID, now: now())
            } else {
                command = try .approveFilms(poll: pollBaseline, baseline: ballotBaseline, memberID: memberID,
                    favoriteOptionIDs: Array(favoriteOptionIDs), now: now())
            }
            submission = command
            guard isCurrent, let writeAuthority = makeAuthority(), writeAuthority.isCurrent,
                  writeAuthority.context == authority?.context,
                  writeAuthority.profileActivationID == authority?.profileActivationID,
                  writeAuthority.actorID == memberID else {
                outcome = .invalidContext; message = MovieNightPollOutcome.invalidContext.message
                sessionWasInvalidated = true
                submission = nil
                return .invalidContext
            }
            let result = await perform(command, writeAuthority)
            guard isCurrent, !Task.isCancelled else { return nil }
            outcome = result; message = result.message
            switch result {
            case .confirmed, .acceptedPendingSync:
                let accepted = nights.pollRecords.first {
                    $0.groupID == command.groupID && $0.id == command.id && $0.actorID == memberID
                }?.ballot
                ballotBaseline = accepted
                let own = Self.ownBallots(poll: pollBaseline, memberID: memberID,
                    ballots: nights.pollBallotsByGroup[pollBaseline.groupId] ?? [])
                requiresReview = accepted == nil || own.count != 1 || own.first != accepted
                if let currentPoll, (try? currentPoll.acceptsBallotBaseline(pollBaseline)) == true { pollBaseline = currentPoll }
                else { requiresReview = true }
                submission = nil
            case .unchanged: submission = nil
            case .storageFailure:
                message = "\(result.message) Deine Eingaben bleiben erhalten. Speicherung prüfen verwendet denselben Auftrag."
            case .conflict: submission = nil; requiresReview = true
            case .permissionDenied: submission = nil; permissionWasDenied = true
            case .invalidContext: submission = nil; sessionWasInvalidated = true
            }
            return result
        } catch {
            message = error.localizedDescription; submission = nil
            return nil
        }
    }

    private static func ownBallots(poll: MovieNightPoll, memberID: UUID?, ballots: [MovieNightPollBallot]) -> [MovieNightPollBallot] {
        guard let memberID else { return [] }
        return ballots.filter { $0.groupId == poll.groupId && $0.pollID == poll.id && $0.memberID == memberID }
    }
}

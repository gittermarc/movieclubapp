import Combine
import Foundation

@MainActor
final class MovieNightFilmPollCreateModel: ObservableObject {
    let id = UUID()
    let openingAuthority: MovieNightPlanningAuthority
    let nights: MovieNightStore
    let movies: MovieStore
    let users: UserStore
    let makeAuthority: @MainActor () -> MovieNightPlanningAuthority?
    let now: @MainActor () -> Date
    let timeZone: TimeZone
    let perform: @MainActor (MovieNightPollCommand, MovieNightPlanningAuthority) async -> MovieNightPollOutcome
    let pickerChanges: MovieNightPickerChanges
    let presentationIdentity: MovieNightPresentationIdentity?
    @Published private(set) var draft: MovieNightFilmPollCreateDraft {
        didSet {
            if oldValue.eventID != draft.eventID || oldValue.presetID != draft.presetID {
                pickerChanges.advance()
            }
        }
    }
    @Published private(set) var isSaving = false
    @Published private(set) var isEditingInvitation = false
    @Published private(set) var isComplete = false
    @Published private(set) var message: String?
    @Published private(set) var outcome: MovieNightPollOutcome?
    @Published private(set) var targetWasInvalidated = false
    private(set) var submission: MovieNightPollCommand?
    private var confirmedEvent: MovieNightEvent?
    private var permissionWasDenied = false
    private var isConflicted = false
    private var optionIDs: [UUID: UUID] = [:]
    private var observations: [AnyCancellable] = []
    private var sourceSnapshot: MovieRoulettePreset?
    private var selectedRefs: [UUID: MovieNightMovieRef] = [:]
    private weak var activeSubmissionAuthority: MovieNightPlanningAuthority?
    private let initialDraft: MovieNightFilmPollCreateDraft

    init(authority: MovieNightPlanningAuthority, nights: MovieNightStore, movies: MovieStore,
         users: UserStore, eventID: UUID? = nil, presetID: UUID? = nil,
         makeAuthority: @escaping @MainActor () -> MovieNightPlanningAuthority?,
         now: @escaping @MainActor () -> Date = { Date() },
         timeZone: TimeZone = .current,
         presentationIdentity: MovieNightPresentationIdentity? = nil,
         perform: (@MainActor (MovieNightPollCommand, MovieNightPlanningAuthority) async -> MovieNightPollOutcome)? = nil) {
        openingAuthority = authority
        self.timeZone = timeZone
        self.presentationIdentity = presentationIdentity
        pickerChanges = MovieNightPickerChanges(nights: nights, users: users, observesPresets: true)
        self.nights = nights; self.movies = movies; self.users = users
        self.makeAuthority = makeAuthority; self.now = now
        self.perform = perform ?? { command, authority in await nights.performPoll(command, authority: authority, now: now()) }
        let groupID = authority.context.groupId ?? ""
        let preset = presetID.flatMap { nights.roulettePreset(for: groupID, presetId: $0) }
        sourceSnapshot = preset
        let candidates = MovieNightFilmPollCandidates(groupID: groupID,
            backlogMovies: movies.backlogMovies, watchedMovies: movies.movies)
        var input = MovieNightFilmPollCreateDraft(eventID: eventID, presetID: presetID)
        // A source is a pool, not consent to publish every film in that pool.
        // PR 10 keeps selection separate from filters and requires explicit taps.
        input.selectedMovieIDs = []
        draft = input; initialDraft = input
        selectedRefs = Dictionary(uniqueKeysWithValues: candidates.eligibleRefs.map { ($0.movieId, $0) })
        for publisher in [movies.objectWillChange, users.objectWillChange, nights.objectWillChange] {
            observations.append(publisher.sink { [weak self] _ in self?.objectWillChange.send() })
        }
        if let presentationIdentity {
            observations.append(presentationIdentity.objectWillChange.sink { [weak self] _ in
                self?.objectWillChange.send()
            })
        }
        observations.append(nights.$eventsByGroup.dropFirst().sink { [weak self] values in
            guard let self, let eventID = self.draft.eventID, !self.isComplete else { return }
            let matches = (values[self.groupID] ?? []).filter { $0.id == eventID }
            if matches.count != 1 || !self.isEligible(matches.first) { self.targetWasInvalidated = true }
            if matches.first != self.confirmedEvent {
                self.confirmedEvent = nil
                self.activeSubmissionAuthority?.permit.invalidate()
            }
        })
        observations.append(movies.$backlogMovies.dropFirst().sink { [weak self, weak movies] values in
            self?.candidatesDidChange(backlog: values, watched: movies?.movies ?? [])
        })
        observations.append(movies.$movies.dropFirst().sink { [weak self, weak movies] values in
            self?.candidatesDidChange(backlog: movies?.backlogMovies ?? [], watched: values)
        })
        observations.append(nights.$presetsByGroup.dropFirst().sink { [weak self] _ in self?.invalidateConfirmation() })
    }

    var groupID: String { openingAuthority.context.groupId ?? "" }
    var isCurrent: Bool { openingAuthority.isCurrent && presentationIdentity?.isCurrent != false }
    var needsStorageRetry: Bool { submission != nil && !isComplete }
    var hasChanges: Bool { !isComplete && draft != initialDraft }
    var protectsDismissal: Bool { isEditingInvitation || isSaving || hasChanges || needsStorageRetry }
    var canEdit: Bool { isCurrent && !isSaving && !isComplete && submission == nil && !isConflicted && !permissionWasDenied }
    private var canChangeSelection: Bool { canEdit && !isEditingInvitation }
    var publishedPollID: UUID? { isComplete ? submission?.pollID : nil }
    var currentEvent: MovieNightEvent? {
        let matches = (nights.eventsByGroup[groupID] ?? []).filter { $0.id == draft.eventID }
        return matches.count == 1 ? matches.first : nil
    }
    var targetEvents: [MovieNightEvent] {
        let events = nights.eventsByGroup[groupID] ?? []
        let counts = Dictionary(grouping: events, by: \.id).mapValues(\.count)
        return events.filter { counts[$0.id] == 1 && isEligible($0) }.sorted { $0.proposedStart < $1.proposedStart }
    }

    /// currentEvent enforces the same uniqueness as targetEvents. After a
    /// suspension only the selected evening needs the journal check.
    func permitsCurrentTarget(_ event: MovieNightEvent?) -> Bool {
        guard let event, currentEvent == event, !targetWasInvalidated else { return false }
        return isEligible(event)
    }

    var presets: [MovieRoulettePreset] { nights.roulettePresets(for: groupID) }
    var currentPreset: MovieRoulettePreset? { draft.presetID.flatMap { nights.roulettePreset(for: groupID, presetId: $0) } }
    var candidateRows: [MovieNightFilmPollCandidateRow] {
        let currentCandidates = candidates
        var rows = MovieNightFilmPollCandidateCatalog.rows(candidates: currentCandidates,
            preset: draft.presetID == nil ? nil : currentPreset ?? sourceSnapshot)
        let sourceIDs = Set(rows.map(\.id))
        for id in draft.selectedMovieIDs where !sourceIDs.contains(id) {
            if let ref = selectedRefs[id] {
                rows.append(.init(ref: ref, availability: currentCandidates.availability(movieID: id),
                    sourceIssue: "Nicht mehr in dieser Quelle · vor Veröffentlichung entfernen"))
            }
        }
        return rows
    }
    var selectedRows: [MovieNightFilmPollCandidateRow] {
        let byID = Dictionary(uniqueKeysWithValues: candidateRows.map { ($0.id, $0) })
        return draft.selectedMovieIDs.compactMap { byID[$0] }
    }
    var openPolls: [MovieNightPoll] {
        draft.eventID.map { nights.openFilmPolls(groupID: groupID, eventID: $0) } ?? []
    }
    var candidates: MovieNightFilmPollCandidates {
        .init(groupID: groupID, backlogMovies: movies.backlogMovies, watchedMovies: movies.movies)
    }
    var targetIsConfirmed: Bool { confirmedEvent != nil && currentEvent == confirmedEvent }
    // A storage retry still previews the exact command, even after a target change.
    var invitationSuggestion: String {
        submission?.targetPoll.title ?? MovieNightPollInvitation.filmSuggestion(
            start: currentEvent?.proposedStart, zone: timeZone)
    }
    var effectiveInvitation: MovieNightPollInvitation {
        draft.invitation.effective(suggestion: invitationSuggestion)
    }
    var validationMessage: String? {
        do { _ = try command(operationID: id); return nil }
        catch { return error.localizedDescription }
    }
    var canSave: Bool {
        isCurrent && !isEditingInvitation && !isSaving && !isComplete && !permissionWasDenied && !isConflicted
            && (needsStorageRetry ? (targetIsConfirmed || hasAcceptedSubmission) : validationMessage == nil)
    }
    private var hasAcceptedSubmission: Bool {
        guard let submission else { return false }
        return nights.pollRecords.contains { $0.id == submission.id && $0.groupID == submission.groupID
            && $0.command == submission && $0.sourceRemoved != true }
    }

    func setInvitationEditing(_ editing: Bool) {
        guard !editing || canEdit else { return }
        isEditingInvitation = editing
    }

    func applyInvitation(_ input: MovieNightPollInvitationInput) -> Bool {
        guard isEditingInvitation, canEdit, input.effective(suggestion: invitationSuggestion).issue == nil else { return false }
        draft.invitation = input
        message = nil
        outcome = nil
        return true
    }

    func edit(_ update: (inout MovieNightFilmPollCreateDraft) -> Void) {
        guard canChangeSelection else { return }
        update(&draft); message = nil; outcome = nil
    }

    func selectEvent(_ id: UUID) {
        guard canChangeSelection, targetEvents.contains(where: { $0.id == id }) else { return }
        draft.eventID = id; confirmedEvent = nil; targetWasInvalidated = false
    }

    func useSource(presetID: UUID?) {
        guard canChangeSelection else { return }
        draft.presetID = presetID
        sourceSnapshot = currentPreset
        draft.selectedMovieIDs = []
        draft.confirmsCandidates = false
        selectedRefs = Dictionary(uniqueKeysWithValues: candidates.eligibleRefs.map { ($0.movieId, $0) })
        message = nil
    }

    func toggle(_ movieID: UUID) {
        guard canChangeSelection else { return }
        if draft.selectedMovieIDs.contains(movieID) { draft.selectedMovieIDs.removeAll { $0 == movieID } }
        else if candidates.eligibleMovieIDs.contains(movieID), draft.selectedMovieIDs.count < MovieNightFilmPollLimits.maximumOptions {
            draft.selectedMovieIDs.append(movieID)
            selectedRefs[movieID] = candidates.eligibleRefs.first { $0.movieId == movieID }
        }
        draft.confirmsCandidates = false
    }

    func confirmTarget() {
        guard canChangeSelection, isEligible(currentEvent), !targetWasInvalidated else { return }
        confirmedEvent = currentEvent
        objectWillChange.send()
    }

    private func invalidateConfirmation() {
        guard !isSaving, !isComplete else { return }
        draft.confirmsCandidates = false
    }

    private func candidatesDidChange(backlog: [Movie], watched: [Movie]) {
        guard !isComplete else { return }
        draft.confirmsCandidates = false
        guard let submission, let content = try? submission.targetPoll.filmContent(),
              !nights.pollRecords.contains(where: { $0.id == submission.id && $0.groupID == submission.groupID }) else { return }
        let current = MovieNightFilmPollCandidates(groupID: groupID, backlogMovies: backlog, watchedMovies: watched)
        let refs = Dictionary(uniqueKeysWithValues: current.eligibleRefs.map { ($0.movieId, $0) })
        if !content.options.allSatisfy({ refs[$0.movieRef.movieId] == $0.movieRef }) {
            isConflicted = true
            activeSubmissionAuthority?.permit.invalidate()
        }
    }

    private func isEligible(_ event: MovieNightEvent?) -> Bool {
        guard let event, event.groupId == groupID, event.proposerUserId == openingAuthority.actorID,
              event.status != .cancelled, event.completionPayload == nil,
              event.planningIssue == nil, event.schedulingIssue == nil, nights.completionPermits.isEmpty else { return false }
        do { return try nights.planningIsBlocked?(groupID, event.id) != true }
        catch { return false }
    }

    private func command(operationID: UUID) throws -> MovieNightPollCommand {
        guard isCurrent, let actor = openingAuthority.actorID else { throw MovieNightPollError.invalidContext }
        guard nights.isLoaded, nights.localPersistenceError == nil, nights.activeContext == openingAuthority.context,
              !movies.isRepairingMovieCache else { throw MovieNightPollError.invalidContext }
        try movies.requireReadableMovieCache(groupId: groupID)
        guard let event = currentEvent, isEligible(event), !targetWasInvalidated else {
            throw MovieNightPollError.invalidInput("Wähle einen aktuellen eigenen Filmabend. Entfernte, abgesagte oder abgeschlossene Abende sind nicht zulässig.")
        }
        guard targetIsConfirmed else { throw MovieNightPollError.invalidInput("Prüfe und bestätige den aktuell angezeigten Zielabend vor Veröffentlichung.") }
        let invitation = effectiveInvitation
        try invitation.validate()
        guard draft.confirmsCandidates else { throw MovieNightPollError.invalidInput("Prüfe die Vorschau und bestätige die ausgewählten Kandidaten.") }
        let options: [MovieNightPollFilmOption]
        let source: MovieNightFilmPollSource?
        if draft.presetID != nil {
            guard let preset = currentPreset else { throw MovieNightPollError.invalidInput("Die gespeicherte Auswahl wurde entfernt. Wähle eine aktuelle Quelle.") }
            options = try candidates.options(preset: preset, selectedMovieIDs: draft.selectedMovieIDs, optionIDsByMovieID: optionIDs)
            source = .init(presetID: preset.id, name: preset.displayName)
        } else {
            options = try candidates.options(selectedMovieIDs: draft.selectedMovieIDs, optionIDsByMovieID: optionIDs)
            source = nil
        }
        return try .createFilmPoll(event: event, creatorID: actor,
            title: invitation.title, note: invitation.note, options: options, source: source,
            pollID: id, contentRevision: id, operationID: operationID, now: now())
    }

    func save() async {
        guard !Task.isCancelled, canSave else { return }
        isSaving = true
        defer { isSaving = false }
        do {
            for movieID in draft.selectedMovieIDs where optionIDs[movieID] == nil { optionIDs[movieID] = UUID() }
            let command = try submission ?? self.command(operationID: id)
            guard let authority = makeAuthority(), isCurrent, authority.isCurrent,
                  authority.context == openingAuthority.context,
                  authority.storeRevision == openingAuthority.storeRevision,
                  authority.actorID == openingAuthority.actorID,
                  authority.profileActivationID == openingAuthority.profileActivationID else {
                message = MovieNightPollOutcome.invalidContext.message; return
            }
            guard targetIsConfirmed || hasAcceptedSubmission else {
                message = "Der Zielabend hat sich geändert. Die vorbereitete Veröffentlichung wird nicht ungeprüft fortgesetzt. Prüfe die Abstimmungsliste nach dem Schließen."
                return
            }
            submission = command
            activeSubmissionAuthority = authority
            defer { activeSubmissionAuthority = nil }
            let result = await perform(command, authority)
            guard isCurrent, authority.isCurrent, !Task.isCancelled else { message = MovieNightPollOutcome.invalidContext.message; return }
            outcome = result; message = result.message
            switch result {
            case .confirmed, .acceptedPendingSync: isComplete = true
            case .storageFailure: message = "\(result.message) Deine Eingaben bleiben erhalten. Speicherung prüfen verwendet denselben Auftrag."
            case .conflict: isConflicted = true
            case .permissionDenied: permissionWasDenied = true
            case .unchanged: submission = nil
            case .invalidContext: break
            }
        } catch { message = error.localizedDescription }
    }
}

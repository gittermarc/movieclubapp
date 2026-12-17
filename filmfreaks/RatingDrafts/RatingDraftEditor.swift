import Foundation
import Combine

/// Owns one visible editor and captures every user change under its existing
/// identity before asynchronous persistence or a context switch can begin.
@MainActor
final class RatingDraftEditor: ObservableObject {
    @Published private(set) var context: RatingDraftEditorContext?
    @Published private(set) var content = RatingDraftContent(scores: [:], fazitScore: nil, comment: "")
    @Published private(set) var isLoading = false
    @Published private(set) var isAvailable = false
    @Published private(set) var isBacklog = false
    @Published private(set) var hasPendingChanges = false
    @Published private(set) var hasDraft = false
    @Published private(set) var needsConflictChoice = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var isSaving = false

    private let store: RatingDraftStore
    private let timing: any RatingSyncTiming
    private var currentDraft: RatingDraft?
    private var submittedRating: Rating?
    private var generation = UUID()
    private var operationError: String?
    private var canAccessDraftStorage = true
    private var submissions: [UUID: RatingDraftSubmission] = [:]
    private var completingSubmissions: Set<UUID> = []
    private var navigationWaiters: [UUID: CheckedContinuation<Void, Never>] = [:]
    private var errorObservation: AnyCancellable?
    private var completedSubmissionID: UUID?
    private(set) var inputRevision = UUID()

    /// Cleanup may legitimately turn draftRevision into nil. Only this receipt
    /// proves that the exact submitted revision was removed by this editor.
    func hasCompleted(_ token: RatingDraftSubmission, inputRevision: UUID) -> Bool {
        completedSubmissionID == token.id && generation == token.editorGeneration
            && context == token.context && self.inputRevision == inputRevision
            && currentDraft == nil && !hasDraft && !hasPendingChanges
            && canEdit && !isSaving && errorMessage == nil
    }

    var canEdit: Bool {
        context != nil && isAvailable && !isBacklog && !isLoading && !needsConflictChoice && canAccessDraftStorage
    }

    var canSubmit: Bool { canEdit && hasPendingChanges && !isSaving }

    /// Read-only checkpoint identity. A member switch must also secure edits
    /// that arrived while an earlier flush was suspended.
    var draftRevision: UUID? { currentDraft?.revision }

    /// Completing an accepted submission may rebase a newer draft without
    /// changing its input revision. A route must checkpoint that final basis.
    func waitForSubmissionBeforeNavigation() async -> Bool {
        let activation = generation
        while generation == activation, isSaving, !Task.isCancelled {
            let id = UUID()
            await withTaskCancellationHandler {
                await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                    if generation != activation || !isSaving || Task.isCancelled {
                        continuation.resume()
                    } else {
                        navigationWaiters[id] = continuation
                    }
                }
            } onCancel: {
                Task { @MainActor [weak self] in
                    self?.navigationWaiters.removeValue(forKey: id)?.resume()
                }
            }
        }
        return generation == activation && !Task.isCancelled
    }

    /// Legacy lookup may use the captured record identity after a member rename.
    /// An explicitly absent baseline must stay absent for a new contribution.
    var baselineRatingID: UUID? {
        if let currentDraft { return currentDraft.baseline?.id }
        return submittedRating?.id
    }

    init(store: RatingDraftStore? = nil, timing: (any RatingSyncTiming)? = nil) {
        self.store = store ?? .shared
        self.timing = timing ?? SystemRatingSyncTiming()
        errorObservation = self.store.$errors.sink { [weak self] _ in
            Task { @MainActor [weak self] in self?.refreshErrorMessage() }
        }
    }

    func activate(
        context nextContext: RatingDraftEditorContext?,
        submittedRating nextRating: Rating?,
        isAvailable: Bool,
        isBacklog: Bool
    ) async {
        if let nextContext, context == nextContext, !isLoading, canAccessDraftStorage {
            self.context = nextContext
            refreshSubmittedRating(nextRating, isAvailable: isAvailable, isBacklog: isBacklog)
            return
        }
        // Every edit has already been staged using the old key. Flush all staged
        // keys before loading; a rapid A → B → C switch still completes A's write.
        let activation = UUID()
        generation = activation
        inputRevision = UUID()
        completedSubmissionID = nil
        context = nextContext
        submittedRating = nextRating
        self.isAvailable = isAvailable
        self.isBacklog = isBacklog
        currentDraft = nil
        hasDraft = false
        hasPendingChanges = false
        needsConflictChoice = false
        operationError = nil
        canAccessDraftStorage = true
        content = Self.content(from: nextRating)
        isLoading = nextContext != nil
        updateSavingState()
        refreshErrorMessage()

        do {
            try await store.flush()
        } catch {
            // A failing previous draft remains queued in the shared store. It
            // must never be relabelled as belonging to the next member or film.
            guard generation == activation else { return }
            operationError = "Entwurf konnte nicht gesichert werden: \(error.localizedDescription)"
            refreshErrorMessage()
        }
        guard generation == activation else { return }
        guard let nextContext else {
            content = Self.content(from: nil)
            isLoading = false
            return
        }

        do {
            let loaded = try await store.load(key: nextContext.key)
            guard generation == activation, context == nextContext else { return }
            currentDraft = loaded
            if let loaded {
                content = loaded.content
                hasDraft = true
                hasPendingChanges = true
                needsConflictChoice = !RatingDraftBaseline.matches(loaded.baseline, submittedRating)
            } else {
                content = Self.content(from: submittedRating)
            }
        } catch {
            guard generation == activation else { return }
            operationError = "Entwurf konnte nicht geladen werden: \(error.localizedDescription)"
            // Editing an unreadable journal could overwrite data the user has
            // not seen. Keep this activation disabled until a successful reload.
            canAccessDraftStorage = false
        }
        guard generation == activation else { return }
        isLoading = false
        refreshErrorMessage()
    }

    /// A store refresh can change the submitted baseline while this editor stays
    /// visible. It never silently replaces an existing local draft.
    func refreshSubmittedRating(_ rating: Rating?, isAvailable: Bool, isBacklog: Bool) {
        submittedRating = rating
        self.isAvailable = isAvailable
        self.isBacklog = isBacklog
        guard !isLoading else { return }
        guard let draft = currentDraft else {
            content = Self.content(from: rating)
            return
        }
        let isOwnSubmission = submissions.values.contains { token in
            token.editorGeneration == generation && token.key == draft.key
                && Self.matchesSubmittedPayload(rating, token.submittedRating)
        }
        if !isOwnSubmission {
            needsConflictChoice = !RatingDraftBaseline.matches(draft.baseline, rating)
        }
    }

    func updateReviewerName(_ name: String) {
        guard let context else { return }
        self.context = RatingDraftEditorContext(key: context.key, writeContext: context.writeContext, reviewerName: name)
    }

    func editScores(_ scores: [RatingCriterion: Int]) {
        guard canEdit, scores != content.scores else { return }
        var edited = content
        edited.scores = scores
        recordEdit(edited)
    }

    func editComment(_ comment: String) {
        guard canEdit, comment != content.comment else { return }
        var edited = content
        edited.comment = comment
        recordEdit(edited)
    }

    func editFazit(_ fazit: Int?) {
        guard canEdit, fazit != content.fazitScore else { return }
        var edited = content
        edited.fazitScore = fazit
        recordEdit(edited)
    }

    /// Explicitly continuing a conflicting draft authorizes using it as the next
    /// edit of the current submitted rating; it does not submit anything itself.
    func continueDraft() {
        guard needsConflictChoice, let draft = currentDraft, context != nil else { return }
        var continued = draft
        inputRevision = UUID()
        continued.baseline = submittedRating
        continued.revision = UUID()
        continued.updatedAt = timing.now
        currentDraft = continued
        needsConflictChoice = false
        stage(continued)
    }

    func loadCurrentRating() async { await discardDraft() }

    func discardDraft() async {
        guard let draft = currentDraft, let context else { return }
        let activation = generation
        isLoading = true
        do {
            let removed = try await store.remove(key: draft.key, matchingRevision: draft.revision)
            guard generation == activation, self.context == context else { return }
            guard removed else {
                operationError = "Der Entwurf wurde inzwischen geändert. Bitte öffne die Bewertung erneut."
                isLoading = false
                refreshErrorMessage()
                return
            }
            currentDraft = nil
            inputRevision = UUID()
            content = Self.content(from: submittedRating)
            hasDraft = false
            hasPendingChanges = false
            needsConflictChoice = false
            operationError = nil
        } catch {
            guard generation == activation else { return }
            operationError = "Entwurf konnte nicht verworfen werden: \(error.localizedDescription)"
        }
        guard generation == activation else { return }
        isLoading = false
        refreshErrorMessage()
    }

    /// Explicit lifecycle checkpoint. Debounced writes also keep running after a
    /// sheet closes because the store is shared independently of the view.
    @discardableResult
    func flush() async -> Bool {
        let activation = generation
        do {
            try await store.flush()
            guard generation == activation else { return false }
            operationError = nil
            refreshErrorMessage()
            return true
        } catch {
            guard generation == activation else { return false }
            operationError = "Entwurf konnte nicht gesichert werden: \(error.localizedDescription)"
            refreshErrorMessage()
            return false
        }
    }

    func beginSubmission() -> RatingDraftSubmission? {
        guard canSubmit, let context, let draft = currentDraft else { return nil }
        completedSubmissionID = nil
        let comment = content.comment.trimmingCharacters(in: .whitespacesAndNewlines)
        let scores = Dictionary(uniqueKeysWithValues: RatingCriterion.allCases.map { ($0, content.scores[$0] ?? 0) })
        var rating = Rating(
            reviewerId: context.key.reviewerId,
            reviewerName: context.reviewerName,
            scores: scores,
            comment: comment.isEmpty ? nil : comment,
            fazitScore: content.fazitScore
        )
        if let existing = submittedRating { rating.id = existing.id }
        let token = RatingDraftSubmission(
            id: UUID(), editorGeneration: generation, context: context, lineageID: draft.id, revision: draft.revision,
            content: content, baseline: draft.baseline, submittedRating: rating
        )
        submissions[token.id] = token
        updateSavingState()
        return token
    }

    /// Returns true only when the caller may show feedback for this exact visible
    /// input revision. Cleanup always uses the captured key, including after a switch.
    func completeSubmission(
        _ token: RatingDraftSubmission,
        result: MovieRatingSaveResult,
        submittedRating acceptedRating: Rating?
    ) async -> Bool {
        guard submissions[token.id] == token, completingSubmissions.insert(token.id).inserted else { return false }
        defer {
            completingSubmissions.remove(token.id)
            submissions.removeValue(forKey: token.id)
            updateSavingState()
            refreshErrorMessage()
        }
        let authoritative = acceptedRating ?? token.submittedRating
        let matchesVisibleDraft = generation == token.editorGeneration && context == token.context && currentDraft?.revision == token.revision
        if result.isLocallyAccepted {
            do {
                let removed = try await store.remove(key: token.key, matchingRevision: token.revision)
                // A newer descendant was typed while saving. Preserve all raw
                // input and rebase only when it still derives from this lineage.
                if var newer = store.latestDraft(key: token.key),
                   newer.id == token.lineageID,
                   newer.revision != token.revision,
                   RatingDraftBaseline.matches(newer.baseline, token.baseline) {
                    newer.baseline = authoritative
                    try store.stage(newer)
                    if generation == token.editorGeneration, context == token.context, currentDraft?.revision == newer.revision {
                        currentDraft = newer
                        submittedRating = authoritative
                        needsConflictChoice = false
                    }
                }
                if removed, matchesVisibleDraft, generation == token.editorGeneration, context == token.context, currentDraft?.revision == token.revision {
                    submittedRating = authoritative
                    currentDraft = nil
                    content = Self.content(from: authoritative)
                    hasDraft = false
                    hasPendingChanges = false
                    needsConflictChoice = false
                    operationError = nil
                    completedSubmissionID = token.id
                }
            } catch {
                if generation == token.editorGeneration, context == token.context {
                    operationError = "Bewertung gespeichert; der Entwurf konnte noch nicht bereinigt werden: \(error.localizedDescription)"
                }
            }
        } else if matchesVisibleDraft, generation == token.editorGeneration, context == token.context {
            operationError = result.feedbackText
        }
        return matchesVisibleDraft && generation == token.editorGeneration && context == token.context && (currentDraft?.revision == token.revision || !hasPendingChanges)
    }

    private func recordEdit(_ edited: RatingDraftContent) {
        guard let context else { return }
        inputRevision = UUID()
        let baseline: Rating?
        if let currentDraft { baseline = currentDraft.baseline } else { baseline = submittedRating }
        let draft = RatingDraft(
            id: currentDraft?.id ?? UUID(), revision: UUID(), key: context.key,
            content: edited, updatedAt: timing.now,
            baseline: baseline
        )
        content = edited
        currentDraft = draft
        hasDraft = true
        hasPendingChanges = true
        stage(draft)
    }

    private func stage(_ draft: RatingDraft) {
        do {
            try store.stage(draft)
            operationError = nil
        } catch {
            operationError = "Entwurf konnte nicht vorgemerkt werden: \(error.localizedDescription)"
        }
        refreshErrorMessage()
    }

    private func refreshErrorMessage() {
        errorMessage = operationError ?? context.flatMap { store.errorMessage(key: $0.key) }
    }

    private func updateSavingState() {
        isSaving = submissions.values.contains { $0.editorGeneration == generation && $0.context == context }
        if !isSaving {
            let pending = Array(navigationWaiters.values)
            navigationWaiters.removeAll()
            for waiter in pending { waiter.resume() }
        }
    }

    private static func content(from rating: Rating?) -> RatingDraftContent {
        let scores = Dictionary(uniqueKeysWithValues: RatingCriterion.allCases.map { ($0, rating?.scores[$0] ?? 0) })
        return RatingDraftContent(scores: scores, fazitScore: rating?.fazitScore, comment: rating?.comment ?? "")
    }

    private static func matchesSubmittedPayload(_ lhs: Rating?, _ rhs: Rating) -> Bool {
        guard var lhs else { return false }
        lhs.updatedAt = rhs.updatedAt
        return RatingDraftBaseline.matches(lhs, rhs)
    }
}

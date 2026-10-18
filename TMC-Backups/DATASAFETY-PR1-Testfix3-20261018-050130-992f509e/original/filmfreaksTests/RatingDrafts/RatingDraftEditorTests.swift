import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingDraftEditorTests {
    @Test func merelyOpeningAndProgrammaticallyRefreshingCreatesNoDraft() async throws {
        let fixture = try RatingDraftEditorFixture()
        let saved = fixture.rating(comment: "Bereits abgegeben")
        await fixture.editor.activate(context: fixture.context, submittedRating: saved, isAvailable: true, isBacklog: false)
        fixture.editor.refreshSubmittedRating(saved, isAvailable: true, isBacklog: false)
        let flushed = await fixture.editor.flush()

        #expect(flushed)
        #expect(fixture.editor.content.comment == "Bereits abgegeben")
        #expect(fixture.editor.hasDraft == false)
        #expect(fixture.editor.hasPendingChanges == false)
        #expect(fixture.store.latestDraft(key: fixture.context.key) == nil)
        let files = try FileManager.default.contentsOfDirectory(atPath: fixture.directory.url.path)
        #expect(files.isEmpty)
    }

    @Test func rawParagraphsAndAllInputsSurviveCloseAndFreshStore() async throws {
        let fixture = try RatingDraftEditorFixture()
        await fixture.open()
        let raw = "  Erster Absatz\n\nZweiter Absatz mit laufendem Wort  \n"
        var scores = Dictionary(uniqueKeysWithValues: RatingCriterion.allCases.map { ($0, 1) })
        scores[.emotion] = 3
        fixture.editor.editScores(scores)
        fixture.editor.editFazit(8)
        fixture.editor.editComment(raw)
        let flushed = await fixture.editor.flush()
        #expect(flushed)

        let restartedStore = RatingDraftStore(rootURL: fixture.directory.url, timing: fixture.clock, debounce: 600)
        let restarted = RatingDraftEditor(store: restartedStore, timing: fixture.clock)
        await restarted.activate(context: fixture.context, submittedRating: nil, isAvailable: true, isBacklog: false)

        #expect(restarted.content.scores == scores)
        #expect(restarted.content.fazitScore == 8)
        #expect(restarted.content.comment == raw)
        #expect(restarted.hasDraft)
        #expect(restarted.hasPendingChanges)
        #expect(restarted.canSubmit)
    }

    @Test func openingWithoutSelectedMemberCannotCreateOrEditDraft() async throws {
        let fixture = try RatingDraftEditorFixture()
        await fixture.editor.activate(context: nil, submittedRating: nil, isAvailable: true, isBacklog: false)
        fixture.editor.editComment("Ohne Mitglied")
        fixture.editor.editFazit(9)
        fixture.editor.editScores([.music: 3])

        #expect(fixture.editor.canEdit == false)
        #expect(fixture.editor.hasDraft == false)
        #expect(fixture.editor.content.comment.isEmpty)
        #expect(fixture.editor.beginSubmission() == nil)
        #expect(fixture.store.latestDraft(key: fixture.context.key) == nil)
    }

    @Test func renamingMemberPreservesDraftAndUsesNewDisplayNameOnSubmission() async throws {
        let fixture = try RatingDraftEditorFixture()
        await fixture.open()
        fixture.editor.editComment("Mein Entwurf")
        let before = try #require(fixture.store.latestDraft(key: fixture.context.key))
        let renamed = RatingDraftEditorContext(key: fixture.context.key, writeContext: fixture.context.writeContext, reviewerName: "Neuer Name")
        await fixture.editor.activate(context: renamed, submittedRating: nil, isAvailable: true, isBacklog: false)
        let after = try #require(fixture.store.latestDraft(key: fixture.context.key))
        let submission = try #require(fixture.editor.beginSubmission())

        #expect(before.revision == after.revision)
        #expect(fixture.editor.content.comment == "Mein Entwurf")
        #expect(submission.submittedRating.reviewerName == "Neuer Name")
        #expect(submission.submittedRating.reviewerId == fixture.context.key.reviewerId)
    }

    @Test func changedSubmittedRatingRequiresExplicitChoiceBeforeEditingOrSaving() async throws {
        let fixture = try RatingDraftEditorFixture()
        let old = fixture.rating(comment: "Alt")
        await fixture.open(submitted: old)
        fixture.editor.editComment("Mein ungesendeter Text")
        let flushed = await fixture.editor.flush()
        #expect(flushed)
        var current = old
        current.comment = "Zwischenzeitlich gespeichert"
        let editor = RatingDraftEditor(store: fixture.store, timing: fixture.clock)
        await editor.activate(context: fixture.context, submittedRating: current, isAvailable: true, isBacklog: false)

        #expect(editor.needsConflictChoice)
        #expect(editor.canEdit == false)
        #expect(editor.beginSubmission() == nil)
        editor.editComment("Darf nicht übernommen werden")
        #expect(editor.content.comment == "Mein ungesendeter Text")

        editor.continueDraft()
        #expect(editor.needsConflictChoice == false)
        #expect(editor.canEdit)
        #expect(editor.content.comment == "Mein ungesendeter Text")
        let rebased = try #require(fixture.store.latestDraft(key: fixture.context.key))
        #expect(rebased.baseline == current)
    }

    @Test func loadingCurrentRatingDiscardsDraftAndRestoresLatestSubmittedValues() async throws {
        let fixture = try RatingDraftEditorFixture()
        let old = fixture.rating(comment: "Gespeicherter Text")
        await fixture.open(submitted: old)
        fixture.editor.editComment("Verwerfen")
        fixture.editor.editFazit(2)
        var current = old
        current.comment = "Aktuelle Bewertung"
        current.fazitScore = 9
        fixture.editor.refreshSubmittedRating(current, isAvailable: true, isBacklog: false)
        await fixture.editor.loadCurrentRating()

        #expect(fixture.editor.content.comment == current.comment)
        #expect(fixture.editor.content.fazitScore == 9)
        #expect(fixture.editor.hasDraft == false)
        #expect(fixture.editor.hasPendingChanges == false)
        let restarted = RatingDraftStore(rootURL: fixture.directory.url)
        let removed = try await restarted.load(key: fixture.context.key)
        #expect(removed == nil)
    }

    @Test func draftKeepsItsOriginalNilBaselineUntilExplicitResolution() async throws {
        let fixture = try RatingDraftEditorFixture()
        await fixture.open()
        fixture.editor.editComment("Erster Text")
        let submission = try #require(fixture.editor.beginSubmission())
        var accepted = submission.submittedRating
        accepted.updatedAt = fixture.clock.now
        fixture.editor.refreshSubmittedRating(accepted, isAvailable: true, isBacklog: false)
        fixture.editor.editComment("Weitergeschrieben")

        let newer = try #require(fixture.store.latestDraft(key: fixture.context.key))
        #expect(newer.baseline == nil)
        #expect(fixture.editor.needsConflictChoice == false)
        #expect(fixture.editor.content.comment == "Weitergeschrieben")
    }

    @Test func missingMovieAndBacklogRetainDraftButDisableEditingAndSubmission() async throws {
        let fixture = try RatingDraftEditorFixture()
        await fixture.open()
        fixture.editor.editComment("Entwurf bleibt erhalten")
        fixture.editor.refreshSubmittedRating(nil, isAvailable: false, isBacklog: false)
        fixture.editor.editComment("Nicht übernehmen")

        #expect(fixture.editor.hasDraft)
        #expect(fixture.editor.content.comment == "Entwurf bleibt erhalten")
        #expect(fixture.editor.canEdit == false)
        #expect(fixture.editor.beginSubmission() == nil)
        fixture.editor.refreshSubmittedRating(nil, isAvailable: true, isBacklog: true)
        #expect(fixture.editor.canEdit == false)
        #expect(fixture.editor.beginSubmission() == nil)
        #expect(fixture.store.latestDraft(key: fixture.context.key)?.content.comment == "Entwurf bleibt erhalten")
    }

    @Test func unreadableDraftDoesNotMislabelAnExistingMovieOrPermitOverwrite() async throws {
        let fixture = try RatingDraftEditorFixture()
        let url = GroupScopedStorage.ratingDraftURL(root: fixture.directory.url, key: fixture.context.key)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let damaged = Data("{nicht-lesbarer-entwurf".utf8)
        try damaged.write(to: url)
        await fixture.open()
        fixture.editor.editComment("Datei darf nicht überschrieben werden")

        #expect(fixture.editor.isAvailable)
        #expect(fixture.editor.canEdit == false)
        #expect(fixture.editor.canSubmit == false)
        #expect(fixture.editor.errorMessage != nil)
        let preserved = try Data(contentsOf: url)
        #expect(preserved == damaged)
    }

    @Test func submissionNormalizesOnlyItsPayloadAndPreventsDoubleSubmit() async throws {
        let fixture = try RatingDraftEditorFixture()
        await fixture.open()
        let raw = "  Text\n\nAbsatz  \n"
        fixture.editor.editComment(raw)
        let token = try #require(fixture.editor.beginSubmission())

        #expect(token.content.comment == raw)
        #expect(token.submittedRating.comment == "Text\n\nAbsatz")
        #expect(token.submittedRating.scores.count == RatingCriterion.allCases.count)
        #expect(fixture.editor.content.comment == raw)
        #expect(fixture.editor.canEdit)
        #expect(fixture.editor.canSubmit == false)
        #expect(fixture.editor.beginSubmission() == nil)
    }

    @Test func lateCompletionAfterMemberRoundTripCannotMarkNewActivationSaved() async throws {
        let fixture = try RatingDraftEditorFixture()
        await fixture.open()
        fixture.editor.editComment("Mitglied A")
        let token = try #require(fixture.editor.beginSubmission())
        let other = fixture.contextFor(reviewer: UUID())
        await fixture.editor.activate(context: other, submittedRating: nil, isAvailable: true, isBacklog: false)
        await fixture.editor.activate(context: fixture.context, submittedRating: nil, isAvailable: true, isBacklog: false)
        fixture.editor.editComment("Neue Eingabe nach Rückkehr")
        let showsFeedback = await fixture.editor.completeSubmission(token, result: .savedPendingSync, submittedRating: token.submittedRating)

        #expect(showsFeedback == false)
        #expect(fixture.editor.hasPendingChanges)
        #expect(fixture.editor.content.comment == "Neue Eingabe nach Rückkehr")
        #expect(fixture.store.latestDraft(key: fixture.context.key)?.content.comment == "Neue Eingabe nach Rückkehr")
    }

    @Test func discardingWhileSaveRunsNeverResurrectsDraftOnCompletion() async throws {
        let fixture = try RatingDraftEditorFixture()
        await fixture.open()
        fixture.editor.editComment("Abgeben")
        let token = try #require(fixture.editor.beginSubmission())
        await fixture.editor.discardDraft()
        let showsFeedback = await fixture.editor.completeSubmission(token, result: .savedPendingSync, submittedRating: token.submittedRating)

        #expect(showsFeedback == false)
        #expect(fixture.editor.hasDraft == false)
        #expect(fixture.store.latestDraft(key: fixture.context.key) == nil)
        let restarted = RatingDraftStore(rootURL: fixture.directory.url)
        let restored = try await restarted.load(key: fixture.context.key)
        #expect(restored == nil)
    }

    @Test func refreshDuringHeldCleanupStillAllowsNewInputWithoutFalseConflict() async throws {
        let directory = try TemporaryDirectory()
        let clock = RatingCoordinatorTestClock()
        let disk = RatingDraftEditorRemovalGate()
        let store = RatingDraftStore(rootURL: directory.url, fileAccess: disk, timing: clock, debounce: 600)
        let editor = RatingDraftEditor(store: store, timing: clock)
        let context = RatingDraftEditorContext(
            key: RatingDraftKey(groupId: nil, movieId: UUID(), reviewerId: UUID()),
            writeContext: MovieRatingWriteContext(groupId: nil, activationID: UUID()),
            reviewerName: "Marc"
        )
        await editor.activate(context: context, submittedRating: nil, isAvailable: true, isBacklog: false)
        editor.editComment("Abgegebene Fassung")
        let token = try #require(editor.beginSubmission())
        var acceptedPayload = token.submittedRating
        acceptedPayload.updatedAt = clock.now
        let accepted = acceptedPayload
        let completion = Task { @MainActor in
            await editor.completeSubmission(token, result: .savedPendingSync, submittedRating: accepted)
        }
        defer { disk.releaseRemoval() }
        let removalStarted = await disk.waitUntilRemovalStarts()
        #expect(removalStarted, "Save cleanup must reach the controlled removal before continuing.")
        guard removalStarted else {
            disk.releaseRemoval()
            _ = await completion.value
            return
        }

        editor.refreshSubmittedRating(accepted, isAvailable: true, isBacklog: false)
        #expect(editor.needsConflictChoice == false)
        #expect(editor.canEdit)
        editor.editComment("Während der Bereinigung weitergeschrieben")
        disk.releaseRemoval()
        let showsFeedback = await completion.value

        #expect(showsFeedback == false)
        #expect(editor.hasPendingChanges)
        #expect(editor.needsConflictChoice == false)
        #expect(editor.content.comment == "Während der Bereinigung weitergeschrieben")
        let pending = try #require(store.latestDraft(key: context.key))
        #expect(pending.content.comment == editor.content.comment)
        #expect(pending.baseline == accepted)
    }
}

@MainActor
private struct RatingDraftEditorFixture {
    let directory: TemporaryDirectory
    let clock: RatingCoordinatorTestClock
    let store: RatingDraftStore
    let editor: RatingDraftEditor
    let context: RatingDraftEditorContext

    init() throws {
        directory = try TemporaryDirectory()
        clock = RatingCoordinatorTestClock()
        store = RatingDraftStore(rootURL: directory.url, timing: clock, debounce: 600)
        editor = RatingDraftEditor(store: store, timing: clock)
        context = RatingDraftEditorContext(
            key: RatingDraftKey(groupId: "group-a", movieId: UUID(), reviewerId: UUID()),
            writeContext: MovieRatingWriteContext(groupId: "group-a", activationID: UUID()),
            reviewerName: "Marc"
        )
    }

    func open(submitted: Rating? = nil) async {
        await editor.activate(context: context, submittedRating: submitted, isAvailable: true, isBacklog: false)
    }

    func rating(comment: String) -> Rating {
        Rating(reviewerId: context.key.reviewerId, reviewerName: context.reviewerName, scores: [.action: 3], comment: comment)
    }

    func contextFor(reviewer: UUID) -> RatingDraftEditorContext {
        RatingDraftEditorContext(
            key: RatingDraftKey(groupId: context.key.groupId, movieId: context.key.movieId, reviewerId: reviewer),
            writeContext: context.writeContext, reviewerName: "Anderes Mitglied"
        )
    }
}

/// Holds only the filesystem worker; the editor and test continue on MainActor.
/// Event-driven observation and a failure deadline keep a missing operation from
/// suspending the entire test run forever. Neither wait blocks MainActor.
nonisolated private final class RatingDraftEditorRemovalGate: RatingDraftFileAccess, @unchecked Sendable {
    private let disk = AtomicRatingDraftFileAccess()
    private let lock = NSLock()
    private let gate = DispatchSemaphore(value: 0)
    private var started = false
    private var waiters: [UUID: CheckedContinuation<Bool, Never>] = [:]

    func readDataIfPresent(at url: URL) throws -> Data? { try disk.readDataIfPresent(at: url) }
    func writeDataAtomically(_ data: Data, to url: URL) throws { try disk.writeDataAtomically(data, to: url) }

    func removeFileIfPresent(at url: URL) throws {
        let waiting = lock.withLock {
            started = true
            let result = Array(waiters.values)
            waiters.removeAll()
            return result
        }
        for waiter in waiting { waiter.resume(returning: true) }
        guard gate.wait(timeout: .now() + 5) == .success else { throw CancellationError() }
        try disk.removeFileIfPresent(at: url)
    }

    func waitUntilRemovalStarts() async -> Bool {
        let observer = UUID()
        return await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
            let alreadyStarted = lock.withLock {
                if started { return true }
                waiters[observer] = continuation
                return false
            }
            if alreadyStarted {
                continuation.resume(returning: true)
            } else {
                DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 5) { [self] in
                    let waiting = lock.withLock { waiters.removeValue(forKey: observer) }
                    waiting?.resume(returning: false)
                }
            }
        }
    }

    func releaseRemoval() { gate.signal() }
}

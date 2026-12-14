import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct ClubRatingDraftFlowTests {
    @Test func resumedSaveKeepsFeedbackUntilTheNextActualEdit() async throws {
        let fixture = try ClubRatingDraftIntegrationFixture()
        defer { fixture.dispose() }
        try await fixture.prepare()
        let id = fixture.base.data.uuid(1)
        let draft = try await fixture.stage(id, text: "  Ein Absatz.\n\nNoch ein Absatz.  ")
        try await fixture.store.flush()
        let session = try fixture.session(fixture.selection(id))
        await session.activate(movieStore: fixture.base.movies, userStore: fixture.base.users)
        let input = MovieRatingInputBindings(editor: session.editor, onEdit: { session.setFeedback(nil) })
        #expect(input.comment.wrappedValue == draft.content.comment)
        let result = await session.save(movieStore: fixture.base.movies, userStore: fixture.base.users)
        #expect(result == .saved)
        try await fixture.settled()
        let accepted = session.editor.content
        #expect(accepted.comment == "Ein Absatz.\n\nNoch ein Absatz.")
        #expect(session.feedbackText == MovieRatingSaveResult.saved.feedbackText)
        let revision = session.editor.inputRevision
        input.comment.wrappedValue = accepted.comment
        input.scores.wrappedValue = accepted.scores
        input.fazit.wrappedValue = accepted.fazitScore
        #expect(session.editor.inputRevision == revision)
        #expect(session.feedbackText == MovieRatingSaveResult.saved.feedbackText)
        #expect(fixture.store.latestDraft(key: draft.key) == nil)
        input.comment.wrappedValue = "Neuer Entwurf"
        #expect(session.editor.inputRevision != revision)
        #expect(session.feedbackText == nil)
        #expect(fixture.store.latestDraft(key: draft.key)?.content.comment == "Neuer Entwurf")
        try await fixture.store.flush()
        fixture.base.resources.persistence.flushPendingWritesForTesting()
        let movies = try fixture.base.resources.persistence.loadMoviesStrict(groupId: draft.key.groupId)
        let ratings = try #require(movies.first { $0.id == id }?.ratings)
        #expect(ratings.count == 1)
        #expect(ratings.first?.comment == accepted.comment)
    }

    @Test func resumeUsesTheSameEditorAndPreservesExactRawContentWithoutSubmitting() async throws {
        let fixture = try ClubRatingDraftIntegrationFixture()
        defer { fixture.dispose() }
        try await fixture.prepare()
        let id = fixture.base.data.uuid(1)
        let draft = try await fixture.stage(id)
        try await fixture.store.flush()
        let writes = fixture.files.writes
        let session = try fixture.session(fixture.selection(id))
        await session.activate(movieStore: fixture.base.movies, userStore: fixture.base.users)
        #expect(session.editor.content == draft.content)
        #expect(session.editor.draftRevision == draft.revision)
        #expect(session.editor.baselineRatingID == nil)
        #expect(session.editor.canSubmit)
        #expect(!session.editor.needsConflictChoice)
        #expect(fixture.store.latestDraft(key: draft.key) == draft)
        #expect(fixture.files.writes == writes)
        #expect(fixture.home.missingRatingCount == 1)
        #expect(fixture.base.movies.movies.first?.ratings.isEmpty == true)
        #expect(fixture.base.movies.pendingRatingChangesCount == 0)
        let restartedStore = RatingDraftStore(rootURL: fixture.base.resources.rootURL.appendingPathComponent("drafts"),
            fileAccess: fixture.files, debounce: 600)
        let restartedCatalog = RatingDraftCatalogModel(store: restartedStore)
        defer { restartedCatalog.stop() }
        restartedCatalog.bind(movieStore: fixture.base.movies, userStore: fixture.base.users)
        try await dataSafetyEventually("A new catalog must restore the same persisted draft") {
            restartedCatalog.snapshot.status == .loaded
        }
        let projection = ClubRatingDraftPresentation.project(home: fixture.home,
            catalog: restartedCatalog.snapshot, movies: fixture.base.movies.movies)
        #expect(projection.resumable.map(\.id) == [id])
        #expect(projection.resumable.first?.summary.revision == draft.revision)
        #expect(try await restartedStore.load(key: draft.key) == draft)
    }

    @Test func changedBaselineStillRequiresTheExistingExplicitConflictChoiceThenSubmissionUpdatesHome() async throws {
        let fixture = try ClubRatingDraftIntegrationFixture()
        defer { fixture.dispose() }
        let data = fixture.base.data
        var movie = data.movie(1)
        let saved = Rating(reviewerId: data.member.id, reviewerName: data.member.name,
            scores: [:], comment: "Aktuell abgegebener Text")
        movie.ratings = [saved]
        try await fixture.prepare(movies: [movie])
        let draft = try await fixture.stage(movie.id, baseline: nil)
        let session = try fixture.session(fixture.selection(movie.id))
        await session.activate(movieStore: fixture.base.movies, userStore: fixture.base.users)
        #expect(session.editor.needsConflictChoice)
        #expect(!session.editor.canSubmit)
        #expect(session.editor.beginSubmission() == nil)
        #expect(fixture.store.latestDraft(key: draft.key) == draft)
        #expect(fixture.base.movies.movies.first?.ratings == [saved])
        session.editor.continueDraft()
        #expect(!session.editor.needsConflictChoice)
        #expect(session.editor.content == draft.content)
        let result = await session.save(movieStore: fixture.base.movies, userStore: fixture.base.users)
        #expect(result == .saved)
        #expect(fixture.store.latestDraft(key: draft.key) == nil)
        try await fixture.settled()
        #expect(fixture.presentation.resumable.isEmpty)
        #expect(fixture.home.missingRatingCount == 0)
        let rating = try #require(fixture.base.movies.movies.first?.ratings.first)
        #expect(rating.id == saved.id)
        #expect(rating.comment == draft.content.comment.trimmingCharacters(in: .whitespacesAndNewlines))
        #expect(fixture.base.ratingTransport.sent.isEmpty)
    }

    @Test func discardingAnUnsubmittedDraftRestoresOnlyTheOpenTaskWhileAnEditedSavedRatingStaysSubmitted() async throws {
        let fixture = try ClubRatingDraftIntegrationFixture()
        defer { fixture.dispose() }
        let data = fixture.base.data
        var rated = data.movie(2)
        rated.ratings = [Rating(reviewerId: data.member.id, reviewerName: data.member.name,
            scores: [:], comment: "Vorhandener Textbeitrag")]
        try await fixture.prepare(movies: [data.movie(1), rated])
        let newDraft = try await fixture.stage(data.uuid(1))
        let editDraft = try await fixture.stage(rated.id, baseline: rated.ratings.first)
        let original = fixture.base.movies.movies
        let first = try fixture.session(fixture.selection(data.uuid(1)))
        await first.activate(movieStore: fixture.base.movies, userStore: fixture.base.users)
        await first.editor.discardDraft()
        #expect(fixture.store.latestDraft(key: newDraft.key) == nil)
        #expect(fixture.home.missingRatingCount == 1)
        #expect(fixture.presentation.missingPreview.map(\.id) == [data.uuid(1)])
        let second = try fixture.session(fixture.selection(rated.id))
        await second.activate(movieStore: fixture.base.movies, userStore: fixture.base.users)
        await second.editor.discardDraft()
        #expect(fixture.store.latestDraft(key: editDraft.key) == nil)
        #expect(fixture.presentation.resumable.isEmpty)
        #expect(fixture.base.movies.movies == original)
        #expect(fixture.home.missingRatingCount == 1)
    }

    @Test func pureTextSubmissionRemovesTheDraftAndSatisfiesTheMissingContributionOnlyAfterSave() async throws {
        let fixture = try ClubRatingDraftIntegrationFixture()
        defer { fixture.dispose() }
        try await fixture.prepare()
        let id = fixture.base.data.uuid(1)
        var draft = try await fixture.stage(id)
        draft.content = RatingDraftContent(comment: "  Nur eine Rezension.  ")
        draft.revision = UUID()
        try fixture.store.stage(draft)
        #expect(fixture.home.missingRatingCount == 1)
        #expect(fixture.presentation.missingPreview.isEmpty)
        let session = try fixture.session(fixture.selection(id))
        await session.activate(movieStore: fixture.base.movies, userStore: fixture.base.users)
        #expect(fixture.home.missingRatingCount == 1)
        #expect(await session.save(movieStore: fixture.base.movies, userStore: fixture.base.users) == .saved)
        try await fixture.settled()
        #expect(fixture.home.missingRatingCount == 0)
        #expect(fixture.home.personalRatingsState == .current)
        #expect(fixture.presentation.resumable.isEmpty)
        #expect(fixture.base.movies.movies.first?.ratings.first?.comment == "Nur eine Rezension.")
        #expect(fixture.base.movies.movies.first?.ratings.first?.fazitScore == nil)
    }
}

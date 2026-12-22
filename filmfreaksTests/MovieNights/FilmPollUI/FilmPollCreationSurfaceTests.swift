import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollCreationSurfaceTests {
    @Test func suggestionUsesDisplayedTargetDayUntilManuallyReplacedAndCanBeRestored() async throws {
        try await withPlanningFixture { f in
            let berlin = try #require(TimeZone(identifier: "Europe/Berlin"))
            let newYork = try #require(TimeZone(identifier: "America/New_York"))
            var january = f.event
            january.proposedStart = try #require(ISO8601DateFormatter().date(from: "2027-01-08T23:30:00Z"))
            var february = january
            february.id = UUID()
            february.proposedStart = try #require(ISO8601DateFormatter().date(from: "2027-02-13T19:00:00Z"))
            f.nights.eventsByGroup[f.group] = [january, february]
            let model = FilmPollUISupport.creation(f, timeZone: berlin)
            #expect(model.effectiveInvitation.title == "Filmwahl" && !model.hasChanges)
            let preselected = FilmPollUISupport.creation(f, eventID: january.id, timeZone: newYork)
            #expect(preselected.effectiveInvitation.title == "Filmwahl am 8. Januar")
            #expect(!preselected.protectsDismissal)
            model.selectEvent(january.id)
            #expect(model.effectiveInvitation.title == "Filmwahl am 9. Januar")
            model.selectEvent(february.id)
            #expect(model.effectiveInvitation.title == "Filmwahl am 13. Februar")

            let manual = MovieNightPollInvitationInput(title: model.invitationSuggestion, note: "Du entscheidest! 🎬")
            model.setInvitationEditing(true)
            let applied = model.applyInvitation(manual)
            model.setInvitationEditing(false)
            #expect(applied)
            model.selectEvent(january.id)
            #expect(model.effectiveInvitation.title == "Filmwahl am 13. Februar")
            model.setInvitationEditing(true)
            let reset = model.applyInvitation(.init(note: manual.note))
            model.setInvitationEditing(false)
            #expect(reset && model.effectiveInvitation.title == "Filmwahl am 9. Januar")
            #expect(model.effectiveInvitation.note == manual.note)
            #expect(model.submission == nil && f.nights.pollRecords.isEmpty)
        }
    }

    @Test func invitationProtectsUnappliedInputAndPublishesTheExactValidatedPreview() async throws {
        try await withPlanningFixture { f in
            FilmPollUISupport.addSecondMovie(f)
            let model = FilmPollUISupport.creation(f, eventID: f.event.id)
            let before = try await f.local.loadConfirmed()
            let original = model.draft
            model.setInvitationEditing(true)
            #expect(model.protectsDismissal && !model.hasChanges)
            model.setInvitationEditing(false)
            #expect(!model.protectsDismissal && model.draft == original)
            FilmPollUISupport.prepare(model, f)
            #expect(model.canSave)
            model.setInvitationEditing(true)
            #expect(!model.canSave)
            await model.save()
            #expect(model.submission == nil)

            let title = String(repeating: "👩🏽‍🚀", count: 80)
            let note = "A\n\nB" + String(repeating: "🍿", count: 996)
            let valid = MovieNightPollInvitationInput(title: title, note: note)
            let invalid: [MovieNightPollInvitationInput] = [.init(title: ""), .init(title: " \n"),
                .init(title: title + "🎬"), .init(title: title, note: note + "!")]
            for input in invalid {
                let accepted = model.applyInvitation(input)
                #expect(!accepted && model.draft.invitation == original.invitation)
            }
            let applied = model.applyInvitation(valid)
            #expect(applied && model.isEditingInvitation && !model.canSave)
            model.setInvitationEditing(false)
            let preview = model.effectiveInvitation
            #expect(preview.title == title && preview.note == note && model.canSave)
            let untouched = try await f.local.loadConfirmed()
            #expect(untouched == before)
            await model.save()
            let saved = try await f.local.loadConfirmed()
            let poll = try #require(saved.pollsByGroup[f.group]?.first)
            #expect(poll.title == preview.title && poll.note == preview.note)
            #expect(saved.pollRecords.count == 1 && model.isComplete)
        }
    }

    @Test func noImplicitTargetOrWriteAndExplicitSelectionEnforcesTwoThroughTwentyMovieIDs() async throws {
        try await withPlanningFixture { f in
            let movies = (1...21).map { index in
                var movie = Movie(title: index < 3 ? "Gleicher Titel" : "Film \(index)", year: "2025")
                movie.groupId = f.group
                return movie
            }
            f.movies.backlogMovies = movies
            let model = FilmPollUISupport.creation(f)
            let before = try await f.local.loadConfirmed()
            #expect(model.currentEvent == nil && !model.canSave && model.targetEvents.map(\.id) == [f.event.id])
            await model.save()
            let noWrite = try await f.local.loadConfirmed()
            #expect(noWrite == before)
            model.selectEvent(f.event.id)
            model.confirmTarget()
            model.edit { $0.selectedMovieIDs = [movies[0].id]; $0.confirmsCandidates = true }
            #expect(!model.canSave)
            model.edit { $0.selectedMovieIDs = Array(movies.prefix(2)).map(\.id); $0.confirmsCandidates = true }
            #expect(model.canSave && model.selectedRows.count == 2)
            #expect(model.selectedRows[0].ref.title == model.selectedRows[1].ref.title)
            #expect(model.selectedRows[0].id != model.selectedRows[1].id)
            model.edit { $0.selectedMovieIDs = movies.map(\.id); $0.confirmsCandidates = true }
            #expect(!model.canSave)
            model.edit { $0.selectedMovieIDs = Array(movies.prefix(20)).map(\.id); $0.confirmsCandidates = true }
            #expect(model.canSave)
            model.toggle(movies[20].id)
            #expect(model.draft.selectedMovieIDs.count == 20)
            model.edit { $0.confirmsCandidates = true }
            await model.save()
            #expect(model.isComplete && !model.canSave)
            let operation = try #require(model.submission)
            await model.save()
            let saved = try await f.local.loadConfirmed()
            let poll = try #require(saved.pollsByGroup[f.group]?.first)
            let content = try poll.filmContent()
            #expect(content.options.count == 20)
            #expect(content.options[0].movieRef.movieId != content.options[1].movieRef.movieId)
            #expect(saved.pollRecords.count == 1 && saved.pollRecords.first?.command == operation)
            #expect(saved.eventsByGroup == before.eventsByGroup)
            #expect(saved.responsesByGroup == before.responsesByGroup)
            #expect(f.movies.backlogMovies == movies)
        }
    }

    @Test func stalePresetReferencesStayExplainedUntilOnlyConfirmedAvailableCandidatesArePublished() async throws {
        try await withPlanningFixture { f in
            var second = Movie(title: "Gleicher Titel", year: "2026")
            second.groupId = f.group
            var foreign = Movie(title: "Fremder Film", year: "2026")
            foreign.groupId = "other-club"
            let removed = MovieNightMovieRef(movieId: UUID(), title: "Entfernter Film", year: "2025", posterPath: nil, tmdbId: nil)
            f.movies.backlogMovies = [f.backlog, second, foreign]
            let presetValue = f.nights.saveRoulettePreset(groupId: f.group, name: "Unsere Auswahl",
                movieRefs: [MovieNightMovieRef(movie: f.backlog), MovieNightMovieRef(movie: second),
                    MovieNightMovieRef(movie: f.watched), MovieNightMovieRef(movie: foreign), removed])
            let preset = try #require(presetValue)
            await f.nights.flushPendingPersistence()
            let before = try await f.local.loadConfirmed()
            let model = FilmPollUISupport.creation(f, eventID: f.event.id, presetID: preset.id)
            #expect(model.candidateRows.count == 5)
            #expect(model.draft.selectedMovieIDs.isEmpty)
            model.toggle(f.backlog.id)
            model.toggle(second.id)
            #expect(Set(model.draft.selectedMovieIDs) == [f.backlog.id, second.id])
            #expect(model.candidateRows.first(where: { $0.id == removed.movieId })?.availability == .removed)
            #expect(model.candidateRows.first(where: { $0.id == f.watched.id })?.availability == .watched)
            #expect(model.candidateRows.first(where: { $0.id == foreign.id })?.availability == .outsideGroup)
            let unavailableHaveReasons = model.candidateRows.filter { $0.availability != .available }
                .allSatisfy { $0.unavailableReason?.isEmpty == false }
            #expect(unavailableHaveReasons)
            #expect(!model.canSave)
            model.confirmTarget()
            model.edit { $0.confirmsCandidates = true }
            #expect(model.canSave)
            await model.save()
            let saved = try await f.local.loadConfirmed()
            let poll = try #require(saved.pollsByGroup[f.group]?.first)
            let content = try poll.filmContent()
            #expect(Set(content.options.map { $0.movieRef.movieId }) == [f.backlog.id, second.id])
            #expect(content.source?.presetID == preset.id && content.source?.name == preset.displayName)
            #expect(saved.presetsByGroup == before.presetsByGroup)
            #expect(f.nights.roulettePreset(for: f.group, presetId: preset.id) == preset)
            #expect(f.movies.backlogMovies == [f.backlog, second, foreign])
        }
    }

    @Test func searchAndVisibleSubsetArePureAndUseMovieIDsInsteadOfTitles() async throws {
        try await withPlanningFixture { f in
            var duplicateTitle = f.backlog
            duplicateTitle.id = UUID()
            let movies = [f.backlog, duplicateTitle]
            let candidates = MovieNightFilmPollCandidates(groupID: f.group, backlogMovies: movies)
            let all = MovieNightFilmPollCandidateCatalog.rows(candidates: candidates, preset: nil,
                search: "tatsächliche")
            let subset = MovieNightFilmPollCandidateCatalog.rows(candidates: candidates, preset: nil,
                search: "1995", visibleMovieIDs: [duplicateTitle.id])
            #expect(all.count == 2 && Set(all.map(\.id)).count == 2)
            #expect(subset.map(\.id) == [duplicateTitle.id])
            #expect(candidates.eligibleMovieIDs == Set(movies.map(\.id)))
            #expect(f.movies.backlogMovies == [f.backlog])
        }
    }
}

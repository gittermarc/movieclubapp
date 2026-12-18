import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightRecommendationMutationTests {
    @Test func realAcceptanceReversesClubOrderWithoutSelectingOrWriting() async throws {
        try await withPlanningFixture { f in
            let sample = try MovieNightRecommendationScenario(f)
            defer { sample.filters.stop() }
            let draft = sample.model.draft
            let session = MovieNightRecommendationSession()
            let firstView = sample.snapshot
            let empty = firstView.request
            try sample.checkRoster(empty, expected: [])
            #expect(!session.isEnabled)
            session.isEnabled = true
            let original = try await sample.run(session)
            #expect(original.orderedIDs == [sample.a, sample.b])
            #expect(!original.hasEvidence && original.reasons.isEmpty)
            #expect(original.acceptedCount == 0 && original.coverage == 0)

            try await sample.answer(.accepted)
            let updated = sample.request
            #expect(updated.key != empty.key)
            #expect(session.result(for: updated) == nil)
            #expect(!firstView.toggle(sample.a, search: ""))
            try sample.checkRoster(updated, expected: [f.member.id])
            await f.nights.flushPendingPersistence()
            let before = try await f.local.loadConfirmed()
            let nightFile = await f.local.fileURLForTesting()
            let paths = [nightFile, f.persistence.fileURLForTesting(kind: .watchedMovies, groupId: f.group),
                         f.persistence.fileURLForTesting(kind: .backlogMovies, groupId: f.group)]
            let bytes = try paths.map { try Data(contentsOf: $0) }
            let defaults = f.resources.defaults.dictionaryRepresentation() as NSDictionary
            let backlog = f.movies.backlogMovies
            let watched = f.movies.movies

            // Start the full club in reverse order to rule out an unchanged fallback.
            let source = MovieTasteSource.capture(movies: f.movies, users: f.users,
                expected: f.movies.ratingWriteContext, memberActivationID: f.users.groupActivationID)
            let club = MovieBacklogRanking.make(source: source, backlog: backlog, watched: watched,
                ordered: backlog.reversed().map { ContentMovieItem(movie: $0) })
            #expect(club.hasEvidence)
            #expect(club.items.map(\.id) == [sample.a, sample.b])
            // A: mean of -3/36 and +4.5/36, then support 2/3 and conflict 1/2.
            let score = try #require(club.items.first?.clubMatch?.score)
            #expect(abs(score - 1.0 / 144.0) < 1e-12)
            let round = try await sample.run(session)
            #expect(round.orderedIDs == [sample.b, sample.a])
            #expect(round.hasEvidence && round.acceptedCount == 1 && round.coverage == 1)
            let reason = try #require(round.reasons[sample.b])
            #expect(reason.contains("Drama"))
            #expect(!reason.contains(f.member.name))
            #expect(round.reasons[sample.a] == nil)
            let picker = sample.snapshot
            #expect(picker.rows(using: session.result(for: updated)).map(\.id) == [sample.b, sample.a])
            session.isEnabled = false
            #expect(session.result(for: updated) == nil)
            #expect(picker.rows(using: session.result(for: updated)).map(\.id) == [sample.a, sample.b])

            #expect(sample.model.draft == draft)
            #expect(draft.selectedMovieIDs.isEmpty)
            #expect(!sample.model.targetIsConfirmed)
            #expect(sample.model.submission == nil)
            #expect(sample.reads.value == 0)
            #expect(f.movies.backlogMovies == backlog && f.movies.movies == watched)
            f.persistence.flushPendingWritesForTesting()
            await f.nights.flushPendingPersistence()
            let after = try await f.local.loadConfirmed()
            let afterBytes = try paths.map { try Data(contentsOf: $0) }
            let afterDefaults = f.resources.defaults.dictionaryRepresentation() as NSDictionary
            #expect(after == before)
            #expect(afterBytes == bytes)
            #expect(afterDefaults == defaults)
        }
    }

    nonisolated enum Change: CaseIterable, Sendable, Equatable { case answer, term, rating }

    @Test(arguments: Change.allCases)
    func heldResultCannotOutliveItsAnswerTermOrRating(_ change: Change) async throws {
        try await withPlanningFixture { f in
            let sample = try MovieNightRecommendationScenario(f)
            defer { sample.filters.stop() }
            try await sample.answer(.accepted)
            try #require(sample.snapshot.toggle(sample.a, search: ""))
            try #require(sample.snapshot.toggle(sample.b, search: ""))
            let original = sample.request
            try sample.checkRoster(original, expected: [f.member.id])
            #expect(original.input?.calculate().orderedIDs == [sample.b, sample.a])
            let gate = SnapshotBuildTestGate()
            defer { gate.release() }
            let session = MovieNightRecommendationSession(calculate: { input in
                let result = input.calculate()
                await gate.holdFirstBuild()
                return result
            })
            session.isEnabled = true
            session.update(original, current: { sample.request })
            try await dataSafetyEventually("Die alte Rangfolge muss vor der Veröffentlichung warten.") {
                gate.isHolding
            }
            switch change {
            case .answer: try await sample.answer(.declined, seconds: 2)
            case .term: try await sample.move()
            case .rating:
                let film = try #require(f.movies.movies.firstIndex { $0.id == MovieTasteClubFixture.id(12) })
                let row = try #require(f.movies.movies[film].ratings.firstIndex { $0.reviewerId == f.member.id })
                f.movies.movies[film].ratings[row].fazitScore = 1
            }
            sample.refreshFilters()
            let latest = sample.request
            #expect(latest.key != original.key)
            try sample.checkRoster(latest, expected: change == .rating ? [f.member.id] : [])
            #expect(session.result(for: latest) == nil)
            if change == .answer {
                // No replacement task yet. The commit itself must read the live request.
                gate.release()
                try await dataSafetyEventually("Die überholte Antwort darf kein Ergebnis liefern.") {
                    gate.hasFinished && !session.isLoading
                }
                #expect(session.result(for: original) == nil)
                #expect(session.result(for: latest) == nil)
            }
            let current = try await sample.run(session)
            #expect(current.orderedIDs == [sample.a, sample.b])
            #expect(current.hasEvidence == (change == .rating))
            #expect(current.acceptedCount == (change == .rating ? 1 : 0))
            gate.release()
            try await dataSafetyEventually("Die alte Berechnung muss abgeschlossen sein.") {
                gate.hasFinished && !session.isLoading
            }
            #expect(session.result(for: original) == nil)
            #expect(session.result(for: latest) == current)

            if change == .term {
                try await sample.answer(.accepted, seconds: 3)
                #expect(sample.request.key != latest.key)
                try sample.checkRoster(sample.request, expected: [f.member.id])
                let fresh = try await sample.run(session)
                #expect(fresh.orderedIDs == [sample.b, sample.a])
            }
            #expect(sample.model.draft.selectedMovieIDs == [sample.a, sample.b])
            #expect(!sample.model.targetIsConfirmed)
            #expect(sample.model.submission == nil)
            #expect(sample.reads.value == 0)
        }
    }
}

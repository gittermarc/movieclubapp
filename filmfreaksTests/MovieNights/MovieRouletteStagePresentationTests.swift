import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieRouletteStagePresentationTests {
    @Test(arguments: [UInt64(1), 42, 2_026])
    func normalAndQuietPresentationsUseTheSamePredeterminedWinner(seed: UInt64) throws {
        var generator = PlanningPresentationRandom(seed: seed)
        let candidates = (1...4).map { index in
            MovieRouletteCandidate(movieRef: MovieNightMovieRef(movieId: UUID(), title: "Film \(index)",
                year: "2026", posterPath: nil, tmdbId: nil), addedAt: nil)
        }
        let planned = MovieRouletteSpinEngine.makePlan(from: candidates, using: &generator)
        let plan = try #require(planned)
        let drawing = MovieRouletteStagePresentation(displayCandidates: plan.displayCandidates,
            activeDisplayIndex: plan.targetIndex, isSpinning: true, winningCandidateId: plan.winningCandidate.id)
        #expect(drawing.phase == .drawing && drawing.candidate == nil)
        let normal = MovieRouletteStagePresentation(displayCandidates: plan.displayCandidates,
            activeDisplayIndex: plan.targetIndex, isSpinning: false, winningCandidateId: plan.winningCandidate.id)
        let quiet = MovieRouletteStagePresentation(displayCandidates: plan.displayCandidates,
            activeDisplayIndex: plan.targetIndex, isSpinning: false, winningCandidateId: plan.winningCandidate.id)
        #expect(normal == quiet && normal.phase == .winner)
        #expect(normal.candidate == plan.winningCandidate)
        #expect(normal.candidate == plan.displayCandidates[plan.targetIndex])
    }

    @Test func emptyIdleAndInvalidIndicesHaveDeterministicFallbacksWithoutNewDraws() {
        let empty = MovieRouletteStagePresentation(displayCandidates: [], activeDisplayIndex: 400,
            isSpinning: false, winningCandidateId: nil)
        #expect(empty.phase == .empty && empty.candidate == nil)
        let candidate = MovieRouletteCandidate(movieRef: MovieNightMovieRef(movieId: UUID(), title: "Ein Film",
            year: "2026", posterPath: nil, tmdbId: nil), addedAt: nil)
        let ready = MovieRouletteStagePresentation(displayCandidates: [candidate], activeDisplayIndex: -1,
            isSpinning: false, winningCandidateId: nil)
        #expect(ready.phase == .ready && ready.candidate == candidate)
        let stale = MovieRouletteStagePresentation(displayCandidates: [candidate], activeDisplayIndex: 200,
            isSpinning: false, winningCandidateId: UUID())
        #expect(stale.phase == .ready && stale.candidate == candidate)
    }
}

private nonisolated struct PlanningPresentationRandom: RandomNumberGenerator {
    var seed: UInt64
    mutating func next() -> UInt64 {
        seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return seed
    }
}

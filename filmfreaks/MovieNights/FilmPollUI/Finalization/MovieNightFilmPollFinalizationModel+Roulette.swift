import Foundation

extension MovieNightFilmPollFinalizationModel {
    var eligiblePool: [MovieNightFilmPollCount] {
        guard let evaluation = comparison?.evaluation else { return [] }
        let pool = Set(MovieNightFilmPollDecisionPool(evaluation: evaluation).optionIDs)
        return evaluation.options.filter { pool.contains($0.option.id) }
    }

    var hasVotes: Bool { eligiblePool.first.map { $0.votes > 0 } == true }
    var canSpin: Bool { canSelect && !eligiblePool.isEmpty && (!hasVotes || eligiblePool.count > 1) }
    var poolTitle: String { hasVotes ? "Unter Gleichstand losen" : "Ohne Favoritenstimmen losen" }
    var poolExplanation: String {
        if eligiblePool.isEmpty { return "Es ist kein zulässiger Kandidat verfügbar. Die Übernahme ist gesperrt." }
        if !hasVotes { return "Noch niemand hat für verfügbare Filme einen Favoriten abgegeben. Es gibt keinen Abstimmungssieger. Du kannst ausdrücklich aus allen zulässigen Kandidaten losen." }
        if eligiblePool.count == 1 { return "Dieser Film liegt eindeutig vorn. Erst deine Bestätigung übernimmt ihn in den bestehenden Filmabend." }
        return "Diese Filme liegen gleichauf. Wähle ausdrücklich einen davon oder lose unter den führenden Filmen. Die Animation ist keine zusätzliche Stimme."
    }

    func select(_ optionID: UUID) {
        guard canSelect, hasVotes, eligiblePool.contains(where: { $0.option.id == optionID }) else { return }
        resetSpin()
        setSelection(optionID: optionID, method: eligiblePool.count == 1 ? .leader : .tieChoice)
    }

    func spin(reduceMotion: Bool = false) {
        guard canSpin, inputStillMatches else { return }
        let pool = eligiblePool.map { MovieRouletteCandidate(movieRef: $0.option.movieRef, addedAt: nil) }
        guard let plan = MovieRouletteSpinEngine.makePlan(from: pool) else { return }
        let generation = inputGeneration
        let selectionMethod: MovieNightFilmPollSelectionMethod = hasVotes ? .tieRoulette : .noVotesRoulette
        let optionID = eligiblePool.first { $0.option.movieRef.movieId == plan.winningCandidate.id }?.option.id
        resetSpin()
        isSpinning = true
        displayCandidates = plan.displayCandidates
        activeDisplayIndex = plan.initialIndex
        spinTask = Task { @MainActor [weak self] in
            await Task.yield()
            guard let self, !Task.isCancelled, self.isCurrent,
                  self.inputGeneration == generation, self.inputStillMatches else { return }
            self.activeDisplayIndex = plan.targetIndex
            do {
                if !reduceMotion { try await Task.sleep(nanoseconds: MovieRouletteSpinEngine.animationDurationNanoseconds) }
            }
            catch { return }
            guard !Task.isCancelled, self.isCurrent, self.inputGeneration == generation,
                  self.inputStillMatches, let optionID else { self.invalidateInput(); return }
            self.winningCandidate = plan.winningCandidate
            self.isSpinning = false
            self.setSelection(optionID: optionID, method: selectionMethod)
        }
    }

    func resetSpin() {
        spinTask?.cancel(); spinTask = nil; isSpinning = false; winningCandidate = nil
        let pool = eligiblePool.map { MovieRouletteCandidate(movieRef: $0.option.movieRef, addedAt: nil) }
        displayCandidates = MovieRouletteSpinEngine.idleStrip(for: pool)
        activeDisplayIndex = MovieRouletteSpinEngine.idleIndex(for: pool)
    }

    /// Leaving only ends this transient animation. It never navigates or writes.
    func stopAnimation() { spinTask?.cancel(); spinTask = nil; isSpinning = false }
}

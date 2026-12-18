import Foundation

extension MovieSearchViewModel {
    /// Only this window receives the local result. Until then leave the
    /// unranked public cards in the private reducer, never on the visible row.
    func projectClub() {
        let kind = MovieDiscoveryShelfKind.personalizedRecommendations
        guard let read = discoveryRead, read.personalIssue == nil,
              let binding = discoveryBinding, binding.permitsClub(read.key),
              acceptsVisibleDiscovery, !Task.isCancelled, var row = club.row else { return }
        let date = dependencies.now()
        row = row.visible(at: date)
        club.row = row
        guard let neutral = row.value, neutral.unfilteredResponse != nil else {
            club.cancelProjection()
            club.displayed = nil
            if discoveryStates[kind] != row { discoveryStates[kind] = row }
            return
        }
        if let displayed = club.displayed, displayed.job.key == read.key,
           displayed.job.neutral.at(date) == neutral {
            club.cancelProjection()
            row.value = displayed.ranked.at(date)
            if discoveryStates[kind] != row { discoveryStates[kind] = row }
            return
        }
        if let pending = club.pending, pending.key == read.key, pending.neutral.at(date) == neutral,
           pending.attempt == club.attempt { return }

        club.cancelProjection()
        let job = MovieSearchClubJob(attempt: club.attempt, epoch: activeDiscoveryToken,
                                     key: read.key, neutral: neutral)
        club.pending = job
        let previous = club.displayed
        row.value = previous?.job.key == read.key ? previous?.ranked.at(date) : nil
        row.phase = row.value == nil ? .loading : .refreshing
        row.errorMessage = nil
        discoveryStates[kind] = row
        let rank = dependencies.rankClub
        club.task = Task.detached(priority: .userInitiated) { [weak self] in
            guard !Task.isCancelled else { return }
            let input = read.rankingInput()
            guard !Task.isCancelled else { return }
            let evidence = MovieSearchClubEvidence(request: read.request, input: input)
            let ranked: MovieDiscoveryShelfValue
            if let previous, previous.job.neutral == neutral, previous.evidence == evidence {
                ranked = previous.ranked
            } else {
                ranked = await rank(neutral, read.request, input)
            }
            guard !Task.isCancelled else { return }
            await self?.publishClub(MovieSearchClubResult(job: job, ranked: ranked, evidence: evidence))
        }
    }

    private func publishClub(_ result: MovieSearchClubResult) {
        let job = result.job
        let kind = MovieDiscoveryShelfKind.personalizedRecommendations
        guard club.pending?.id == job.id, club.attempt == job.attempt,
              job.epoch == activeDiscoveryToken else { return }
        club.pending = nil
        club.task = nil
        guard !Task.isCancelled, acceptsVisibleDiscovery, isCurrent(context: job.key.context),
              let read = discoveryRead, read.key == job.key, currentDiscoveryInput == read.input,
              discoveryBinding?.permitsClub(job.key) == true, var row = club.row else {
            discoveryStates[kind]?.interrupt()
            return
        }
        let date = dependencies.now()
        row = row.visible(at: date)
        guard let neutral = job.neutral.at(date), row.value == neutral,
              let ranked = result.ranked.at(date) else {
            club.row = row
            club.displayed = nil
            row.value = nil
            discoveryStates[kind] = row
            return
        }
        club.displayed = result
        row.value = ranked
        discoveryStates[kind] = row
    }

    func cancelClubWait(attempt: UUID, key: MovieSearchReadKey?) {
        guard club.attempt == attempt, let pending = club.pending, pending.key == key else { return }
        club.cancelProjection()
        discoveryStates[.personalizedRecommendations]?.interrupt()
    }
}

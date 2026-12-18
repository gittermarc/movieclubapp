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
        let feedback = discoveryFeedback
        guard feedback.isReady else {
            club.cancelProjection()
            club.displayed = nil
            let waiting = MovieDiscoveryShelfState(kind: kind, subtitle: nil, phase: .loading)
            if discoveryStates[kind] != waiting { discoveryStates[kind] = waiting }
            return
        }
        guard let neutral = row.value else {
            club.cancelProjection()
            club.displayed = nil
            if discoveryStates[kind] != row { discoveryStates[kind] = row }
            return
        }
        let previous = club.displayed
        let sameSource = previous?.job.key == read.key && previous?.job.neutral.at(date) == neutral
            && previous?.job.feedback.context == feedback.context
        if sameSource, let displayed = previous, displayed.job.feedback == feedback {
            club.cancelProjection()
            row.showRanked(displayed.ranked.at(date))
            if discoveryStates[kind] != row { discoveryStates[kind] = row }
            return
        }
        if let pending = club.pending, pending.key == read.key, pending.neutral.at(date) == neutral,
           pending.feedback == feedback, pending.attempt == club.attempt { return }

        club.cancelProjection()
        let publication = sameSource ? previous?.job.publication : nil
        let job = MovieSearchClubJob(publication: publication ?? UUID(), attempt: club.attempt,
            epoch: activeDiscoveryToken, key: read.key, neutral: neutral, feedback: feedback)
        club.pending = job
        let canKeep = previous?.job.key == read.key && previous?.job.feedback == feedback
        row.value = canKeep ? previous?.ranked.at(date) : nil
        row.phase = row.value == nil ? .loading : .refreshing
        row.errorMessage = nil
        discoveryStates[kind] = row
        let rank = dependencies.rankClub
        #if DEBUG && targetEnvironment(simulator)
        let meter = binding.measurement
        #endif
        club.task = Task.detached(priority: .userInitiated) { [weak self] in
            guard !Task.isCancelled else { return }
            #if DEBUG && targetEnvironment(simulator)
            let start = meter?.mark()
            #endif
            let input = read.rankingInput()
            #if DEBUG && targetEnvironment(simulator)
            meter?.record("profileMS", since: start)
            #endif
            guard !Task.isCancelled else { return }
            let evidence = MovieSearchClubEvidence(request: read.request, input: input)
            let ranked: MovieDiscoveryShelfValue
            if let previous, previous.job.neutral == neutral, previous.evidence == evidence,
               previous.job.feedback == feedback {
                ranked = previous.ranked
            } else {
                ranked = await rank(neutral, read.request, input, feedback.hiddenIDs)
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
              discoveryBinding?.permitsClub(job.key) == true, job.feedback == discoveryFeedback,
              var row = club.row else {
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
        if let previous = club.displayed, previous.job.publication == job.publication {
            relocateHiddenAnchor(from: previous.ranked, to: ranked)
        }
        club.displayed = result
        row.showRanked(ranked)
        discoveryStates[kind] = row
    }

    private func relocateHiddenAnchor(from previous: MovieDiscoveryShelfValue, to next: MovieDiscoveryShelfValue) {
        let key = MovieDiscoveryShelfKind.personalizedRecommendations.rawValue
        guard let anchor = shelfScrollPositionIDs[key] else { return }
        let updated = next.presenting(clubMode).shelf.results
        guard !updated.contains(where: { $0.id == anchor }) else { return }
        let old = previous.presenting(clubMode).shelf.results
        let index = old.firstIndex(where: { $0.id == anchor }) ?? 0
        shelfScrollPositionIDs[key] = updated.indices.contains(index) ? updated[index].id : updated.last?.id
    }

    func cancelClubWait(attempt: UUID, key: MovieSearchReadKey?) {
        guard club.attempt == attempt, let pending = club.pending, pending.key == key else { return }
        club.cancelProjection()
        discoveryStates[.personalizedRecommendations]?.interrupt()
    }
}

private extension MovieDiscoveryShelfState {
    /// Keep the neutral reducer's retry/deadline state even when all of the
    /// locally visible cards have been hidden.
    mutating func showRanked(_ ranked: MovieDiscoveryShelfValue?) {
        value = ranked
        if phase == .ready, ranked?.shelf.results.isEmpty == true { phase = .empty }
    }
}

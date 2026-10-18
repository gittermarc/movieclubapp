import Foundation

extension AppRefreshCoordinator {
    func isCurrent(_ batch: AppRefreshBatch) -> Bool {
        guard let services else { return false }
        return !Task.isCancelled && batch.runtimeID == runtimeID &&
            batch.contextGeneration == contextGeneration && services.currentContext() == batch.context
    }

    func execute(_ batch: AppRefreshBatch) async -> AppRefreshResult {
        guard let services, isCurrent(batch) else { return superseded(batch.context) }
        let discovery = await services.discover()
        guard isCurrent(batch), discovery.isCurrent, services.isDiscoveryCurrent(discovery.ticket) else {
            return superseded(batch.context)
        }
        var result = AppRefreshResult(context: batch.context, status: .succeeded, discovery: discovery)
        if batch.context.groupId == nil {
            services.alignContext(batch.context)
            if let problem = accountProblem(in: discovery) {
                result.problem = problem
                result.status = discovery.account == .noAccount || discovery.account == .restricted ? .blocked : .failed
            } else if discovery.phase != .loaded || !discovery.owned.isComplete || !discovery.shared.isComplete {
                result.status = .failed
                result.problem = discovery.problems.first ?? GroupDiscoveryFailure(kind: .temporary, message: "Die Prüfung der Cloud-Gruppen ist noch nicht vollständig abgeschlossen.")
            } else {
                guard isCurrent(batch), services.isDiscoveryCurrent(discovery.ticket) else { return superseded(batch.context) }
                services.flushPending(batch.context, batch.retriesPendingRatings)
                batch.ratingsFlushed = batch.retriesPendingRatings
                if batch.ratingsFlushed, pendingRatingRetryContext == batch.context { pendingRatingRetryContext = nil }
                guard isCurrent(batch), services.isDiscoveryCurrent(discovery.ticket) else { return superseded(batch.context) }
                result.status = .localOnly
            }
            return result
        }
        if let problem = routingProblem(for: batch.context, discovery: discovery) {
            result.problem = problem
            result.status = problem.kind == .missing || problem.kind == .permissionDenied ||
                (discovery.account == .noAccount || discovery.account == .restricted) ? .blocked : .failed
            return result
        }
        guard services.networkIsAvailable() else {
            result.status = .failed
            result.problem = GroupDiscoveryFailure(kind: .temporary, message: "Keine Netzwerkverbindung. Die gespeicherte Gruppe bleibt ausgewählt.")
            return result
        }

        services.alignContext(batch.context)
        guard isCurrent(batch), services.isDiscoveryCurrent(discovery.ticket) else { return superseded(batch.context) }
        services.flushPending(batch.context, batch.retriesPendingRatings)
        batch.ratingsFlushed = batch.retriesPendingRatings
        if batch.ratingsFlushed, pendingRatingRetryContext == batch.context { pendingRatingRetryContext = nil }
        guard isCurrent(batch), services.isDiscoveryCurrent(discovery.ticket) else { return superseded(batch.context) }

        let movies = await services.refreshMovies(batch.context, batch.requiresFreshRead)
        guard isCurrent(batch), services.isDiscoveryCurrent(discovery.ticket) else { return superseded(batch.context) }
        if movies == .superseded { return superseded(batch.context) }
        result.domains[.movies] = movies

        let members = await services.refreshMembers(batch.context, batch.requiresFreshRead)
        guard isCurrent(batch), services.isDiscoveryCurrent(discovery.ticket) else { return superseded(batch.context) }
        if members == .superseded { return superseded(batch.context) }
        result.domains[.members] = members

        let movieNights = await services.refreshMovieNights(batch.context, batch.requiresFreshRead)
        guard isCurrent(batch), services.isDiscoveryCurrent(discovery.ticket) else { return superseded(batch.context) }
        if movieNights == .superseded { return superseded(batch.context) }
        result.domains[.movieNights] = movieNights

        let goals = await services.refreshGoals(batch.context)
        guard isCurrent(batch), services.isDiscoveryCurrent(discovery.ticket) else { return superseded(batch.context) }
        if goals == .superseded { return superseded(batch.context) }
        result.domains[.goals] = goals

        for domain in [AppRefreshDomain.movies, .members, .movieNights, .goals] {
            if case let .failed(message, retryAfter)? = result.domains[domain] {
                result.status = .failed
                if result.problem == nil {
                    result.problem = GroupDiscoveryFailure(kind: .other, message: message, retryAfter: retryAfter)
                } else if let retryAfter {
                    let previousRetryAfter = result.problem?.retryAfter ?? 0
                    result.problem?.retryAfter = max(previousRetryAfter, retryAfter)
                }
            } else if result.domains[domain] == .skipped {
                result.status = .failed
                if result.problem == nil {
                    let name: String
                    switch domain {
                    case .movies: name = "Filme"
                    case .members: name = "Mitglieder"
                    case .movieNights: name = "Filmabende"
                    case .goals: name = "Ziele"
                    }
                    result.problem = GroupDiscoveryFailure(kind: .other, message: "Die erforderliche Aktualisierung für \(name) wurde nicht ausgeführt.")
                }
            }
        }
        return result
    }

    func routingProblem(for context: MovieRatingWriteContext, discovery: GroupDiscoveryResult) -> GroupDiscoveryFailure? {
        guard let groupID = context.groupId else { return nil }
        if let problem = accountProblem(in: discovery) { return problem }
        if let entry = discovery.entry(for: groupID), entry.availability == .verified,
           GroupDiscoveryValidation.isValid(entry.context) {
            return nil
        }
        if let problem = discovery.problem(for: groupID) { return problem }

        // Only the pre-existing non-UUID public route may proceed without a
        // zone context, and only after an authoritative complete discovery.
        let complete = discovery.phase == .loaded && discovery.owned.isComplete && discovery.shared.isComplete
        if complete, UUID(uuidString: groupID) == nil, !groupID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return nil
        }
        if complete {
            return GroupDiscoveryFailure(kind: .missing, message: "Die ausgewählte Gruppe ist nicht mehr verfügbar oder du hast keinen Zugriff darauf.")
        }
        return discovery.problems.first ?? GroupDiscoveryFailure(kind: .temporary, message: "Die ausgewählte Gruppe konnte noch nicht vollständig geprüft werden.")
    }

    func accountProblem(in discovery: GroupDiscoveryResult) -> GroupDiscoveryFailure? {
        switch discovery.account {
        case .available: return nil
        case .noAccount:
            return discovery.accountProblem ?? GroupDiscoveryFailure(kind: .account, message: "Du bist nicht bei iCloud angemeldet. Die gespeicherten Daten bleiben erhalten.")
        case .restricted:
            return discovery.accountProblem ?? GroupDiscoveryFailure(kind: .permissionDenied, message: "Der Zugriff auf iCloud ist für diesen Account eingeschränkt.")
        case .notChecked, .couldNotDetermine, .temporarilyUnavailable:
            return discovery.accountProblem ?? GroupDiscoveryFailure(kind: .temporary, message: "Der iCloud-Account konnte noch nicht zuverlässig geprüft werden.")
        }
    }
}

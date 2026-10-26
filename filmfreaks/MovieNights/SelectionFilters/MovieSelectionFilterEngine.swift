import Foundation

nonisolated enum MovieSelectionFilterStatus: Equatable, Sendable {
    case matching, notMatching, unknown
}

nonisolated struct MovieSelectionFilterEvaluation: Equatable, Sendable {
    let status: MovieSelectionFilterStatus
    let reasons: [String]
    let freshnessDescription: String?
}

nonisolated enum MovieSelectionFilterEngine {
    /// Pool construction avoids allocating explanations and date formatting for
    /// every candidate. Detailed reasons are created only when inspected.
    static func status(facts: MovieSelectionCandidateFacts, state: MovieSelectionFilterState,
                       providers: MovieSelectionProviderFacts? = nil, now: Date = Date()) -> MovieSelectionFilterStatus {
        guard state.isActive else { return .matching }
        var unknown = false
        if !state.genreIDs.isEmpty, facts.genreIDs.isDisjoint(with: state.genreIDs) {
            if facts.genresComplete { return .notMatching }
            unknown = true
        }
        if let maximum = state.maximumRuntimeMinutes {
            if let runtime = facts.runtimeMinutes, runtime > 0 {
                if runtime > maximum { return .notMatching }
            } else { unknown = true }
        }
        if state.streaming.enabled {
            let streamingStatus = providerStatus(facts: facts, state: state, providers: providers, now: now)
            if streamingStatus == .notMatching { return .notMatching }
            if streamingStatus == .unknown { unknown = true }
        }
        return unknown ? .unknown : .matching
    }

    static func evaluate(facts: MovieSelectionCandidateFacts, state: MovieSelectionFilterState,
                         providers: MovieSelectionProviderFacts? = nil, now: Date = Date()) -> MovieSelectionFilterEvaluation {
        guard state.isActive else {
            return .init(status: .matching, reasons: [], freshnessDescription: nil)
        }
        var statuses: [MovieSelectionFilterStatus] = []
        var reasons: [String] = []
        if !state.genreIDs.isEmpty {
            if !facts.genreIDs.isDisjoint(with: state.genreIDs) {
                statuses.append(.matching)
                reasons.append("Genre passt zur Auswahl.")
            } else if facts.genresComplete {
                statuses.append(.notMatching)
                reasons.append("Keines der ausgewählten Genres ist vorhanden.")
            } else {
                statuses.append(.unknown)
                reasons.append("Genre ist lokal nicht vollständig bekannt.")
            }
        }
        if let maximum = state.maximumRuntimeMinutes {
            if let runtime = facts.runtimeMinutes, runtime > 0 {
                let matches = runtime <= maximum
                statuses.append(matches ? .matching : .notMatching)
                reasons.append(matches ? "\(runtime) Minuten: bis \(maximum) Minuten erfüllt." : "\(runtime) Minuten: länger als \(maximum) Minuten.")
            } else {
                statuses.append(.unknown)
                reasons.append("Laufzeit ist lokal nicht bekannt. \(facts.cacheStatus.explanation)")
            }
        }
        if state.streaming.enabled {
            statuses.append(providerStatus(facts: facts, state: state, providers: providers, now: now))
            if let validation = state.streaming.validationMessage { reasons.append(validation) }
            else if facts.tmdbID == nil { reasons.append("Keine TMDb-ID vorhanden; Streamingverfügbarkeit ist unbekannt.") }
            else if let providers { reasons.append(providers.explanation(for: state.streaming, now: now)) }
            else { reasons.append("Streamingverfügbarkeit im gewählten Land ist noch nicht geprüft.") }
        }
        let status: MovieSelectionFilterStatus = statuses.contains(.notMatching)
            ? .notMatching : (statuses.allSatisfy { $0 == .matching } ? .matching : .unknown)
        let cacheExplanation: String
        if let cachedAt = facts.cachedAt {
            cacheExplanation = "\(facts.cacheStatus.explanation) Stand: \(cachedAt.formatted(date: .abbreviated, time: .shortened))."
        } else {
            cacheExplanation = facts.cacheStatus.explanation
        }
        var freshness = state.genreIDs.isEmpty ? cacheExplanation
            : "\(facts.genreSourceDescription) \(cacheExplanation)"
        if state.streaming.enabled {
            let streaming = providers?.freshnessDescription ?? "Streaming: kein bestätigter Datenstand für das gewählte Land."
            freshness = state.genreIDs.isEmpty && state.maximumRuntimeMinutes == nil
                ? streaming : "\(freshness) \(streaming)"
        }
        return .init(status: status, reasons: reasons, freshnessDescription: freshness)
    }

    static func includes(_ evaluation: MovieSelectionFilterEvaluation, state: MovieSelectionFilterState) -> Bool {
        state.validationMessage == nil && (evaluation.status == .matching || (state.includeUnknown && evaluation.status == .unknown))
    }

    private static func providerStatus(facts: MovieSelectionCandidateFacts, state: MovieSelectionFilterState,
                                       providers: MovieSelectionProviderFacts?, now: Date) -> MovieSelectionFilterStatus {
        guard facts.tmdbID != nil, state.streaming.validationMessage == nil else { return .unknown }
        return providers?.status(for: state.streaming, now: now) ?? .unknown
    }
}

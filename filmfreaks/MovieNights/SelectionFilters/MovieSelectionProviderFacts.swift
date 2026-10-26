import Foundation

/// A real cache result bound to the exact requested country, separate from
/// provider catalog membership. Expiry is checked again at decision time.
nonisolated struct MovieSelectionProviderFacts: Sendable {
    let regionCode: String
    let result: MoviePlanningProvidersResult

    init(regionCode: String, result: MoviePlanningProvidersResult) {
        self.regionCode = WatchProvidersRegionSettings.normalizedRegionCode(regionCode) ?? regionCode
        self.result = result
    }

    func isConfirmedFresh(at now: Date) -> Bool {
        guard result.isConfirmedFresh, let cachedAt = result.cachedAt,
              let expiresAt = result.expiresAt, cachedAt <= now, now <= expiresAt else { return false }
        return true
    }

    func status(for filter: MovieSelectionStreamingFilter, now: Date) -> MovieSelectionFilterStatus {
        guard filter.enabled else { return .matching }
        guard filter.isValid, filter.normalizedRegionCode == regionCode,
              isConfirmedFresh(at: now) else { return .unknown }
        guard result.outcome == .offers, let country = result.country else { return .notMatching }
        let matches = filter.offerTypes.contains { type in
            type.providers(in: country).contains { filter.providerIDs.contains($0.provider_id) }
        }
        return matches ? .matching : .notMatching
    }

    func explanation(for filter: MovieSelectionStreamingFilter, now: Date) -> String {
        if let validation = filter.validationMessage { return validation }
        guard filter.normalizedRegionCode == regionCode else {
            return "Für das gewählte Land liegen keine passenden Prüfdaten vor."
        }
        let countryName = WatchProvidersRegionSettings.germanDisplayName(for: regionCode)
        guard isConfirmedFresh(at: now) else {
            if result.cachedAt != nil && result.outcome != .unknown {
                return "\(countryName): Angebote nur zuletzt bekannt; ausdrücklich erneut prüfen."
            }
            if result.cachedAt != nil, result.outcome == .unknown,
               result.status == .fresh || result.status == .stale || result.status == .expired {
                return "\(countryName): Vorhandener Cache ohne bestätigtes Angebotsergebnis; ausdrücklich erneut prüfen."
            }
            return "\(countryName): Streamingverfügbarkeit noch nicht aktuell prüfbar. \(result.status.explanation)"
        }
        if status(for: filter, now: now) == .matching {
            return "\(countryName): Bei mindestens einem gewählten Anbieter in einer gewählten Angebotsart verfügbar."
        }
        return "\(countryName): Frisch geprüft; kein Angebot für diese Anbieter und Angebotsarten."
    }

    var freshnessDescription: String {
        let countryName = WatchProvidersRegionSettings.germanDisplayName(for: regionCode)
        guard let date = result.cachedAt else { return "Streaming \(countryName): kein bestätigter Datenstand." }
        return "Streaming \(countryName) · Stand: \(date.formatted(date: .abbreviated, time: .shortened))."
    }

    /// Real source link, if supplied by TMDb; no manufactured deep links.
    var sourceURL: URL? {
        guard let link = result.country?.link, let url = URL(string: link),
              url.scheme == "https" || url.scheme == "http" else { return nil }
        return url
    }
}

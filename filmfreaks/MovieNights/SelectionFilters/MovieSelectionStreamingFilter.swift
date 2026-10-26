import Foundation

nonisolated enum MovieSelectionOfferType: String, CaseIterable, Identifiable, Hashable, Sendable {
    case flatrate, free, ads, rent, buy

    var id: String { rawValue }
    var title: String {
        switch self {
        case .flatrate: return "Abo"
        case .free: return "Kostenlos"
        case .ads: return "Mit Werbung"
        case .rent: return "Leihen"
        case .buy: return "Kaufen"
        }
    }

    func providers(in country: TMDbWatchProvidersCountry) -> [TMDbWatchProvider] {
        switch self {
        case .flatrate: return country.flatrate ?? []
        case .free: return country.free ?? []
        case .ads: return country.ads ?? []
        case .rent: return country.rent ?? []
        case .buy: return country.buy ?? []
        }
    }
}

/// Transient planning criteria. This never writes personal preferences or
/// claims that a provider is subscribed to by any member of the group.
nonisolated struct MovieSelectionStreamingFilter: Equatable, Sendable {
    var enabled = false
    var regionCode = ""
    var providerIDs: Set<Int> = []
    var offerTypes: Set<MovieSelectionOfferType> = [.flatrate, .free, .ads]

    private static let regionCodes = Set(Locale.Region.isoRegions.map(\.identifier))

    var normalizedRegionCode: String? {
        guard let value = WatchProvidersRegionSettings.normalizedRegionCode(regionCode),
              Self.regionCodes.contains(value) else { return nil }
        return value
    }

    var validationMessage: String? {
        guard enabled else { return nil }
        guard normalizedRegionCode != nil else { return "Bitte ein gültiges Land für die Streamingprüfung wählen." }
        guard providerIDs.contains(where: { $0 > 0 }) else { return "Bitte mindestens einen Streaminganbieter wählen." }
        guard !offerTypes.isEmpty else { return "Bitte mindestens eine Angebotsart wählen." }
        return nil
    }

    var isValid: Bool { enabled && validationMessage == nil }

    var summary: String {
        guard enabled else { return "Streamingfilter aus" }
        guard let region = normalizedRegionCode else { return "Streaming: Land wählen" }
        let offers = MovieSelectionOfferType.allCases.filter { offerTypes.contains($0) }.map(\.title)
        return "\(WatchProvidersRegionSettings.germanDisplayName(for: region)): \(providerIDs.count) Anbieter · \(offers.joined(separator: "/"))"
    }
}

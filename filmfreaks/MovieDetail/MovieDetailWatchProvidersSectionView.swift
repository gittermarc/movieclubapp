//
//  MovieDetailWatchProvidersSectionView.swift
//  filmfreaks
//
//  Extracted from MovieDetailView.swift.
//

internal import SwiftUI

struct MovieDetailWatchProvidersSectionView: View {
    @MovieDetailTheme private var theme
    let isLoading: Bool
    let didLoad: Bool
    let country: TMDbWatchProvidersCountry?
    let link: URL?
    let regionCode: String
    let isAutomatic: Bool
    let onPickRegion: () -> Void

    private var preferredProviderIDs: Set<Int> {
        WatchProviderPreferencesStore().preferredProviderIDs(regionCode: regionCode)
    }

    var body: some View {
        Group {
            if isLoading {
                MovieDetailSectionCard(title: "Streaming-Verfügbarkeit") {
                    countryButton
                    HStack(spacing: 10) {
                        ProgressView()
                        Text("Suche Streaming-Anbieter …")
                            .font(.subheadline)
                            .foregroundStyle(theme.metadata)
                    }
                }
            } else if didLoad {
                MovieDetailSectionCard(title: "Streaming-Verfügbarkeit") {
                    countryButton
                    if let country,
                       !country.bestEffortProviders.isEmpty {
                        WatchProvidersAvailabilityView(country: country, link: link, preferredProviderIDs: preferredProviderIDs)
                    } else {
                        WatchProvidersNoDataHintView(
                            regionCode: regionCode,
                            isAutomatic: isAutomatic,
                            onShowOtherCountries: onPickRegion
                        )
                    }
                }
            }
        }
    }

    private var countryButton: some View {
        Button(action: onPickRegion) {
            Label(
                "\(WatchProvidersRegionSettings.germanDisplayName(for: regionCode))\(isAutomatic ? " · Automatisch" : "")",
                systemImage: "globe"
            )
            .font(.subheadline)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
        .appearanceSecondaryAction()
        .accessibilityLabel("Streaming-Land: \(WatchProvidersRegionSettings.germanDisplayName(for: regionCode))")
        .accessibilityHint("Wählt ein anderes Land für die Verfügbarkeit.")
        .accessibilityIdentifier("movie.detail.providers.country")
    }
}

#Preview {
    MovieDetailWatchProvidersSectionView(
        isLoading: true,
        didLoad: false,
        country: nil,
        link: nil,
        regionCode: "DE",
        isAutomatic: false,
        onPickRegion: {}
    )
    .padding()
    .environmentObject(DisplaySettings())
}

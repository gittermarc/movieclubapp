//
//  SearchResultDetailWatchProvidersSectionView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 17.01.26.
//

internal import SwiftUI

struct SearchResultDetailWatchProvidersSectionView: View {
    @MovieDetailTheme private var theme

    let isLoading: Bool
    let didLoad: Bool
    let country: TMDbWatchProvidersCountry?
    let link: URL?
    let effectiveRegionCode: String
    let isAutomatic: Bool
    let onShowOtherCountries: () -> Void

    private var preferredProviderIDs: Set<Int> {
        WatchProviderPreferencesStore().preferredProviderIDs(regionCode: effectiveRegionCode)
    }

    var body: some View {
        SearchResultDetailSectionCard(title: "Streaming-Verfügbarkeit") {
            Button(action: onShowOtherCountries) {
                Label(countryLabel, systemImage: "globe.europe.africa")
                    .font(.subheadline.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(minHeight: 44, alignment: .leading)
            }
            .appearanceSecondaryAction()
            .accessibilityLabel("Streaming-Land: \(countryLabel). Land auswählen")
            .accessibilityIdentifier("search.detail.providers.country")

            if isLoading {
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Suche Streaming-Anbieter …")
                        .font(.subheadline)
                        .foregroundStyle(theme.metadata)
                }
            } else if didLoad {
                if let country = country,
                   !country.bestEffortProviders.isEmpty {
                    WatchProvidersAvailabilityView(country: country, link: link, preferredProviderIDs: preferredProviderIDs)
                } else {
                    WatchProvidersNoDataHintView(
                        regionCode: effectiveRegionCode,
                        isAutomatic: isAutomatic
                    ) {
                        onShowOtherCountries()
                    }
                }
            }
        }
    }

    private var countryLabel: String {
        let name = WatchProvidersRegionSettings.germanDisplayName(for: effectiveRegionCode)
        return isAutomatic ? "\(name) · automatisch" : name
    }
}

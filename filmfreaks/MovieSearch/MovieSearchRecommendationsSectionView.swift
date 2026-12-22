//
//  MovieSearchRecommendationsSectionView.swift
//  filmfreaks
//

internal import SwiftUI

struct MovieSearchRecommendationsSectionView<Card: View>: View {
    @MovieSearchTheme private var theme

    @EnvironmentObject private var displaySettings: DisplaySettings

    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.layoutDirection) private var direction

    let recommendations: [TMDbMovieResult]
    let isLoading: Bool
    let errorMessage: String?
    let seedTitle: String?
    let lastUpdated: Date?


    let onRefresh: () -> Void
    @ViewBuilder let cardContent: (TMDbMovieResult) -> Card

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            MovieSearchAdaptiveRow(primaryMinimum: 120, spacing: 8,
                forceVertical: textSize.isAccessibilitySize, direction: direction) {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .foregroundStyle(.tint)
                    Text("Inspiration")
                        .foregroundStyle(theme.text)
                        .font(.subheadline.weight(.semibold))
                }

                Button(action: onRefresh) {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.clockwise")
                        Text("Aktualisieren")
                    }
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .frame(minHeight: 44)
                    .appearanceSoftLabel(displaySettings, standardFill: displaySettings.tintSoftBackground)
                    .clipShape(Capsule())
                    .overlay {
                        if let palette = theme.palette {
                            Capsule().strokeBorder(palette.controlOutline,
                                lineWidth: palette.accessibility.increasedContrast ? 2 : 1)
                                .allowsHitTesting(false).accessibilityHidden(true)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal)

            if let seedTitle, !seedTitle.isEmpty {
                Text("Basierend auf „\(seedTitle)“ und ähnlichen Filmen")
                    .font(.caption)
                    .foregroundStyle(theme.metadata)
                    .padding(.horizontal)
            } else {
                Text("Filme, die zu deinem Geschmack passen könnten")
                    .font(.caption)
                    .foregroundStyle(theme.metadata)
                    .padding(.horizontal)
            }

            if isLoading {
                MovieSearchRecommendationsSkeletonView()
            } else if let err = errorMessage {
                Text(err)
                    .font(.caption)
                    .foregroundStyle(theme.metadata)
                    .padding(.horizontal)
                    .padding(.bottom, 4)
            } else if recommendations.isEmpty {
                Text("Noch keine Empfehlungen. Füge erst ein paar Filme zu „Gesehen“ hinzu (mit TMDb-ID), dann wird’s hier spannend. 🍿")
                    .font(.caption)
                    .foregroundStyle(theme.metadata)
                    .padding(.horizontal)
                    .padding(.bottom, 4)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(recommendations) { result in
                            cardContent(result)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 2)
                }
            }

            if let lastUpdated,
               !isLoading,
               errorMessage == nil,
               !recommendations.isEmpty {
                Text("Zuletzt aktualisiert: \(lastUpdated.formatted(date: .abbreviated, time: .shortened))")
                    .font(.caption2)
                    .foregroundStyle(theme.metadata)
                    .padding(.horizontal)
                    .padding(.bottom, 2)
            }
        }
        .padding(.top, 2)
        .padding(.bottom, 6)
    }
}

internal import SwiftUI

extension SearchResultDetailView {
    @ViewBuilder
    func detailContent(onDone: @escaping () -> Void) -> some View {
        SearchResultDetailHeroHeaderView(
            posterPath: details?.poster_path ?? result.poster_path,
            posterURL: posterURL,
            title: titleText,
            yearText: yearText,
            tmdbRating: details?.vote_average ?? result.vote_average,
            backdropURL: heroBackdropURL,
            runtimeText: runtimeText,
            certificationText: certificationText
        )

        SearchResultDetailAddToListSectionView(
            isInWatched: isInWatched,
            isInBacklog: isInBacklog,
            isContextCurrent: isCurrentContext,
            makeMovie: createMovie,
            onAddToWatched: addMetadataMovieToWatched,
            onAddToBacklog: addMetadataMovieToBacklog,
            onDone: onDone
        )

        SearchResultDetailTitleSectionView(taglineText: taglineText)

        MovieDetailAdaptiveColumns {
            if let overviewText {
                SearchResultDetailOverviewSectionView(
                    overviewText: overviewText,
                    isExpanded: $isOverviewExpanded
                )
            }

            SearchResultDetailWatchProvidersSectionView(
                isLoading: isLoadingWatchProviders,
                didLoad: didLoadWatchProviders,
                country: watchProvidersCountry,
                link: watchProvidersLink,
                effectiveRegionCode: effectiveWatchProvidersRegionCode,
                isAutomatic: isWatchProvidersRegionAutomatic
            ) {
                showWatchProvidersRegionPicker = true
            }
        } trailing: {
            SearchResultDetailFilmInfoSectionView(
                runtimeText: runtimeText,
                genreNames: genreNames,
                director: director,
                onTapDirector: directorPerson.map { person in
                    { selectPerson(personId: person.id, name: person.name, role: "Regie") }
                }
            )

            if trailerKey != nil {
                SearchResultDetailTrailerInlineBlockView(
                    previewURL: trailerPreviewURL,
                    trailerWatchURL: trailerWatchURL,
                    isTrailerSafariShown: $isTrailerSafariShown
                )
            }
        }

        metadataLoadStatus

        MovieMetadataAdditionalFactsSectionView(
            releaseDateText: releaseDateText,
            originalTitleText: originalTitleText,
            originalLanguageText: originalLanguageText,
            factsPresentation: factsPresentation
        )

        MovieMetadataCastSectionView(castList: castList) { personId, name, role in
            selectPerson(personId: personId, name: name, role: role)
        }
        MovieMetadataKeywordsDisclosureView(keywordNames: keywordNames)

        if let collectionPresentation {
            MovieCollectionSectionView(
                presentation: collectionPresentation,
                onOpenDetail: openMetadataDetail,
                onAddToBacklog: addMetadataResultToBacklog
            )
        }

        if let recommendationsPresentation {
            MovieRecommendationsSectionView(
                presentation: recommendationsPresentation,
                onOpenDetail: openMetadataDetail,
                onAddToBacklog: addMetadataResultToBacklog
            )
        }
    }

    @ViewBuilder
    private var metadataLoadStatus: some View {
        if isLoading {
            SearchResultDetailSectionCard {
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Lade zusätzliche Infos …")
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }

        if let errorMessage {
            SearchResultDetailSectionCard {
                Label(errorMessage, systemImage: "exclamationmark.triangle")
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("search.detail.metadata.error")
            }
        }
    }
}

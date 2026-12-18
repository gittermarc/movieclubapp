internal import SwiftUI

extension MovieDetailView {
    func detailContent(recommendations: MovieDetailRecommendationFeed) -> some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing + 8) {
            MovieMetadataHeroHeaderView(
                posterURL: heroPosterURL,
                backdropURL: heroBackdropURL,
                posterFallbackBackgroundURL: heroPosterFallbackBackgroundURL,
                title: movie.title,
                yearText: movie.year,
                tmdbRating: movie.tmdbRating,
                groupRating: ratingEligibility.canSubmitRating
                    ? movie.groupAverage(for: displaySettings.ratingDisplayMode) : nil,
                runtimeText: runtimeText,
                certificationText: certificationText
            )

            ratingAccess

            MovieDetailTitleSectionView(
                title: movie.title, year: movie.year, taglineText: taglineText,
                releaseDateText: nil, originalTitleText: nil,
                originalLanguageText: nil, tmdbRating: nil
            )

            MovieDetailOverviewSectionView(
                overviewText: overviewText, isExpanded: $isOverviewExpanded
            )

            MovieDetailAdaptiveColumns {
                personalInformation
            } trailing: {
                additionalInformation
            }

            MovieMetadataAdditionalFactsSectionView(
                releaseDateText: releaseDateText, originalTitleText: originalTitleText,
                originalLanguageText: originalLanguageText, factsPresentation: factsPresentation
            )

            MovieMetadataCastSectionView(castList: castList) { id, name, role in
                selectedPerson = SelectedPerson(id: id, name: name, subtitle: role)
            }
            MovieMetadataKeywordsDisclosureView(keywordNames: keywordNames)

            if let collectionPresentation {
                MovieCollectionSectionView(
                    presentation: collectionPresentation,
                    onOpenDetail: openMetadataDetail,
                    onAddToBacklog: addMetadataResultToBacklog
                )
            }

            if let presentation = recommendations.presentation {
                MovieRecommendationsSectionView(
                    presentation: presentation,
                    onOpenDetail: openMetadataDetail,
                    onAddToBacklog: addMetadataResultToBacklog,
                    onHide: recommendations.onHide
                )
            } else if !recommendations.isReady, !loadCoordinator.recommendations.isEmpty {
                Text("Mehr wie dieser Film").font(.headline)
            }
        }
    }

    @ViewBuilder
    private var ratingAccess: some View {
        if ratingEligibility.canSubmitRating {
            MovieDetailRatingAccessView(
                ownActionTitle: ownRatingActionTitle,
                ratingsCount: movie.ratings.count,
                hasDraft: ratingDraftStatus.context == ratingDraftContext && ratingDraftStatus.hasDraft,
                errorMessage: ratingDraftStatus.context == ratingDraftContext ? ratingDraftStatus.errorMessage : nil,
                onOwnRating: { openRatingFlow(entry: .ownRating) },
                onGroupRatings: { openRatingFlow(entry: .groupRatings) }
            )
        } else if ratingEligibility == .unavailable {
            MovieDetailSectionCard {
                Label("Film nicht mehr verfügbar", systemImage: "film")
                Text("Ein vorhandener Bewertungsentwurf bleibt lokal erhalten. Er kann den Film nicht wiederherstellen.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        } else {
            MovieDetailRatingsLockedCardView(movieTitle: movie.title)
        }
    }

    private var personalInformation: some View {
        let target = personalInfoEditor.target
        let current = personalInfoEditor.currentMovie(for: target)
        return VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing + 8) {
            MovieDetailWatchProvidersSectionView(
                isLoading: loadCoordinator.isLoadingWatchProviders,
                didLoad: loadCoordinator.didLoadWatchProviders,
                country: loadCoordinator.watchProvidersCountry,
                link: loadCoordinator.watchProvidersLink,
                regionCode: effectiveWatchProvidersRegionCode,
                isAutomatic: isWatchProvidersRegionAutomatic
            ) {
                showWatchProvidersRegionPicker = true
            }

            MovieDetailSectionCard(title: isBacklog ? "Backlog" : "Gesehen") {
                MovieDetailWatchedSectionView(
                    isBacklog: isBacklog,
                    watchedDate: current?.watchedDate,
                    localWatchedLocation: personalInfoEditor.locationBinding(for: target),
                    localSuggestedBy: personalInfoEditor.suggestedByBinding(for: target),
                    locationOptions: locationOptions,
                    suggestedByOptions: suggestedByOptions,
                    onEditDate: { personalInfoEditor.beginDateSelection(for: target) },
                    onRemoveDate: {
                        if let date = current?.watchedDate {
                            personalInfoEditor.removeDate(for: target, expectedDate: date)
                        }
                    },
                    onMarkAsWatched: { markAsWatched(target: target) }
                )
                .disabled(current == nil)
            }

            metadataLoadStatus
        }
    }

    private var additionalInformation: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing + 8) {
            MovieMetadataCoreInfoSectionView(
                runtimeText: runtimeText, genreNames: genreNames, director: director,
                onTapDirector: directorPerson.map { person in
                    { selectedPerson = SelectedPerson(id: person.id, name: person.name, subtitle: "Regie") }
                }
            )

            if let trailerKey {
                MovieDetailTrailerSectionView(
                    movie: movie, trailerKey: trailerKey,
                    previewURL: trailerPreviewURL, trailerWatchURL: trailerWatchURL,
                    isTrailerSafariShown: $isTrailerSafariShown
                )
            }

        }
    }

    @ViewBuilder
    private var metadataLoadStatus: some View {
        if loadCoordinator.isLoadingDetails {
            MovieDetailSectionCard {
                HStack {
                    ProgressView()
                    Text("Lade zusätzliche Infos …").font(.subheadline)
                }
                .accessibilityIdentifier("movie.detail.metadata.loading")
            }
        }
        if let error = loadCoordinator.detailsError {
            MovieDetailSectionCard {
                Label(error, systemImage: "exclamationmark.triangle")
                    .font(.caption)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("movie.detail.metadata.error")
            }
        }
    }
}

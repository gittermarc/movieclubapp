//
//  MovieDetailView+TMDb.swift
//  filmfreaks
//
//  Created by Marc Fechner on 06.02.26.
//

internal import SwiftUI

extension MovieDetailView {

    // MARK: - TMDb Load

    @MainActor
    func loadDetails() async {
        let context = movieStore.ratingWriteContext
        let requestedMovie = movie
        let moviePatch = await loadCoordinator.loadDetails(
            for: requestedMovie,
            effectiveRegionCode: effectiveWatchProvidersRegionCode
        )
        guard let moviePatch, movieStore.ratingWriteContext == context,
              movie.id == requestedMovie.id, movie.tmdbId == requestedMovie.tmdbId,
              movie.groupId == requestedMovie.groupId else { return }

        let appliedInStore = movieStore.applyLoadedMoviePatch(
            moviePatch,
            toMovieId: movie.id,
            isBacklog: isBacklog
        )

        if appliedInStore == false {
            moviePatch.apply(to: &movie)
        }
    }

    @MainActor
    func reloadWatchProvidersOnly() async {
        await loadCoordinator.reloadWatchProvidersIfNeeded(
            for: movie.tmdbId,
            effectiveRegionCode: effectiveWatchProvidersRegionCode
        )
    }
}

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
    func loadDetails(target: MovieDetailEditTarget) async {
        guard let requestedMovie = personalInfoEditor.currentMovie(for: target) else { return }
        let moviePatch = await loadCoordinator.loadDetails(
            for: requestedMovie,
            effectiveRegionCode: effectiveWatchProvidersRegionCode,
            isCurrent: { personalInfoEditor.currentMovie(for: target)?.tmdbId == requestedMovie.tmdbId }
        )
        guard let moviePatch, let latest = personalInfoEditor.currentMovie(for: target),
              latest.tmdbId == requestedMovie.tmdbId,
              latest.groupId == requestedMovie.groupId else { return }
        movieStore.applyLoadedMoviePatch(
            moviePatch,
            toMovieId: target.movieID,
            isBacklog: target.isBacklog
        )
    }

    @MainActor
    func reloadWatchProvidersOnly(target: MovieDetailEditTarget) async {
        guard let current = personalInfoEditor.currentMovie(for: target) else { return }
        await loadCoordinator.reloadWatchProvidersIfNeeded(
            for: current.tmdbId,
            effectiveRegionCode: effectiveWatchProvidersRegionCode,
            isCurrent: { personalInfoEditor.currentMovie(for: target)?.tmdbId == current.tmdbId }
        )
    }
}

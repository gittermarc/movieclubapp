//
//  SearchResultDetailView+MetadataActions.swift
//  filmfreaks
//

internal import SwiftUI

extension SearchResultDetailView {
    func openMetadataDetail(_ result: TMDbMovieResult) {
        guard isCurrentContext else { return }
        metadataDetailResult = result
    }

    func addMetadataResultToBacklog(_ result: TMDbMovieResult) {
        addMetadataMovieToBacklog(MovieSearchMapper.convertToMovie(result))
    }

    @discardableResult
    func addMetadataMovieToWatched(_ movie: Movie) -> MovieStoreAddResult? {
        guard isCurrentContext else { return nil }
        return collection.add(movie, to: .watched, actionContext: actionContext)
    }

    @discardableResult
    func addMetadataMovieToBacklog(_ movie: Movie) -> MovieStoreAddResult? {
        guard isCurrentContext else { return nil }
        return collection.add(movie, to: .backlog, actionContext: actionContext)
    }
}

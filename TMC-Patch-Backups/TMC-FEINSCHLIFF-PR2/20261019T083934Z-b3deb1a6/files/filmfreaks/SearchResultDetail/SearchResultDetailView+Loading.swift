//
//  SearchResultDetailView+Loading.swift
//  filmfreaks
//

internal import SwiftUI

extension SearchResultDetailView {

    var loadIdentity: SearchResultDetailLoadIdentity {
        SearchResultDetailLoadIdentity(
            movieID: result.id,
            regionCode: effectiveWatchProvidersRegionCode,
            currentContext: collection.currentContext
        )
    }

    func loadIfNeeded() async {
        guard isCurrentContext else { return }
        loadCoordinator.suspendInFlightLoads()
        if loadCoordinator.details?.id == result.id {
            await reloadWatchProvidersOnly()
        } else {
            await loadDetails()
        }
    }

    func reloadWatchProvidersOnly() async {
        guard isCurrentContext else { return }
        await loadCoordinator.reloadWatchProvidersIfNeeded(
            for: result.id,
            effectiveRegionCode: effectiveWatchProvidersRegionCode,
            isCurrent: { collection.isCurrent(context) }
        )
    }

    func loadDetails() async {
        guard isCurrentContext else { return }
        _ = await loadCoordinator.loadDetails(
            for: result,
            effectiveRegionCode: effectiveWatchProvidersRegionCode,
            isCurrent: { collection.isCurrent(context) }
        )
    }
}

struct SearchResultDetailLoadIdentity: Equatable {
    let movieID: Int
    let regionCode: String
    let currentContext: MovieRatingWriteContext
}

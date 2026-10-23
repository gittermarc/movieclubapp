import Foundation

/// Separate admission for actual drafts. The missing-only action is unchanged.
nonisolated enum ClubRatingDraftActionResolver {
    static func resolve(_ selection: ClubRatingDraftSelection, context: ClubHomeContext,
                        input: ClubHomeSnapshotInput, catalog: RatingDraftCatalogSnapshot?) -> ClubHomeActionResolver.Resolution {
        guard selection.context == context, context == input.context, context.hasPersonalContext,
              input.sourceState.isCollectionAvailable,
              ClubRatingDraftSelection.matches(context: context, scope: selection.scope) else {
            return .unavailable("Gruppe oder Profil wurde geändert. Bitte öffne den Entwurf erneut im Club.")
        }
        guard input.movies.contains(where: { $0.id == selection.summary.key.movieId }),
              let catalog, catalog.scope?.allowedMovieIDs.contains(selection.summary.key.movieId) == true else {
            return .unavailable("Dieser Film ist nicht mehr in deiner aktuellen Gesehen-Sammlung verfügbar. Die Entwurfsliste wurde aktualisiert.")
        }
        guard selection.isCurrent(in: catalog) else {
            return .unavailable("Dieser Entwurf wurde inzwischen geändert oder entfernt. Die Liste wurde aktualisiert. Bitte wähle den aktuellen Eintrag.")
        }
        return .navigate(.rating(MovieRatingFlowRequest(movieId: selection.summary.key.movieId,
            writeContext: context.writeContext, entry: .ownRating, resumeDraft: selection)))
    }
}

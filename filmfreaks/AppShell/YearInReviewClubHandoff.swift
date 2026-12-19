import Foundation

/// A short-lived action for the existing window. Only the final admission
/// supplies the statistics destination. No retained profile or year travels with it.
@MainActor
struct YearInReviewClubHandoff {
    let navigation: AppShellState
    let home: ClubHomeModel
    let movies: MovieStore

    func start(
        _ request: ClubHomeActionRequest,
        using coordinator: AppRatingHandoffCoordinator,
        afterClosingSheet: @escaping @MainActor (@escaping @MainActor () -> Void) -> Void
    ) {
        guard request.action == .yearInReview, resolve(request) != nil else { return }
        let revision = UUID()
        coordinator.request({ [weak coordinator] in
            // The editor has actually disappeared. An independent root sheet
            // can still defer the operation, so do not retain this resolution.
            guard resolve(request) != nil else { return }
            afterClosingSheet { [weak coordinator] in
                guard coordinator?.navigationRevision == revision,
                      let destination = resolve(request) else { return }
                navigation.apply(destination, context: request.context.writeContext)
            }
        }, id: revision, admission: {
            // Validate after the asynchronous checkpoint, before dismissing.
            resolve(request) != nil
        })
    }

    private func resolve(_ request: ClubHomeActionRequest) -> AppNavigationIntent? {
        let context = request.context
        guard navigation.context == context.writeContext,
              movies.ratingWriteContext == context.writeContext,
              home.contextProvider?() == context else {
            navigation.feedbackMessage = "Gruppe oder Profil wurde geändert. Bitte öffne die Aktion erneut im Club."
            home.refresh()
            return nil
        }
        switch ClubHomeActionResolver.resolve(request, input: home.inputProvider?()) {
        case .navigate(let intent):
            return intent
        case .unavailable(let message):
            navigation.feedbackMessage = message
            home.refresh()
            return nil
        }
    }
}

internal import SwiftUI

extension AppShellView {
    func openMovieNightRating(_ route: MovieNightRatingRoute) {
        guard hasAppeared, navigation.context == route.request.writeContext else { return }
        guard route.isCurrent else { reportUnavailableMovieNightRating(route); return }
        ratingHandoff.request {
            afterClosingSheet {
                guard hasAppeared,
                      movieStore.ratingWriteContext == route.request.writeContext,
                      navigation.context == route.request.writeContext else { return }
                guard route.isCurrent else { reportUnavailableMovieNightRating(route); return }
                navigation.apply(.rating(route.request), context: route.request.writeContext)
            }
        }
    }

    private func reportUnavailableMovieNightRating(_ route: MovieNightRatingRoute) {
        guard hasAppeared, navigation.context == route.request.writeContext else { return }
        navigation.feedbackMessage = "Film oder Profil wurde inzwischen geändert. Bitte öffne Film bewerten erneut im aktuellen Filmabend."
    }
}

internal import SwiftUI

extension AppShellView {
    func openMovieNightPollResult(_ route: MovieNightPollResultRoute) {
        guard hasAppeared, navigation.context == route.context, route.isCurrent else { return }
        ratingHandoff.request({
            afterClosingSheet {
                guard hasAppeared, route.isCurrent,
                      movieStore.ratingWriteContext == route.context,
                      navigation.context == route.context else { return }
                navigation.apply(.movieNight(route.eventID), context: route.context)
            }
        }, admission: {
            hasAppeared && route.isCurrent && movieStore.ratingWriteContext == route.context && navigation.context == route.context
        })
    }
}

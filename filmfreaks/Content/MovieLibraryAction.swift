internal import SwiftUI

/// Requests handled by the app shell, never by a second library sheet router.
enum MovieLibraryAction {
    case search
    case members
    case groups
    case rate(MovieRatingFlowRequest)
}

enum ClubContextAction {
    case groups
    case members
    case activity
}

extension ContentView {
    func handleLibraryAction(_ action: MovieLibraryAction) {
        switch action {
        case .search:
            trackSearchOpened()
            route = .movieSearch
        case .members: route = .users
        case .groups: route = .groupSettings
        case .rate(let request): route = .movieRating(request)
        }
    }

    func handleContextAction(_ action: ClubContextAction) {
        switch action {
        case .groups: route = .groupSettings
        case .members: route = .users
        case .activity: route = .activity
        }
    }
}

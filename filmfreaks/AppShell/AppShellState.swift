import Foundation
import Combine
internal import SwiftUI

/// One instance per window. Feature models and all domain stores live elsewhere.
@MainActor
final class AppShellState: ObservableObject {
    @Published var selectedTab: AppTab = .club {
        didSet {
            if oldValue != selectedTab { updateReviewVisibility() }
            if selectedTab != .club, pendingActivityFeedback != nil { pendingActivityFeedback = nil }
        }
    }
    @Published var clubPath: [AppClubDestination] = [] {
        didSet {
            if clubPath != [.activity], pendingActivityFeedback != nil { pendingActivityFeedback = nil }
        }
    }
    @Published var moviesPath: [AppMovieSelection] = []
    // Presentation is independent of a retained film; writes use the movie navigation helpers.
    @Published var movieCompactColumn: NavigationSplitViewColumn = .sidebar
    var movieNavigationRevision = UUID()
    // Timeline contributes its own typed film destinations to this same stack.
    @Published var statsPath = NavigationPath() {
        willSet {
            guard let opening = yearInReviewOpening,
                  newValue != NavigationPath([AppStatisticsDestination.yearInReview(opening.id)]) else { return }
            opening.close()
            yearInReviewOpening = nil
        }
    }
    private(set) var yearInReviewOpening: YearInReviewOpening?

    func endYearInReview() {
        if yearInReviewOpening != nil { statsPath = NavigationPath() }
    }

    @Published var settingsPath: [SettingsDestination] = []
    private(set) lazy var collectionExport = CollectionExportWindow(navigation: self)
    @Published var presentation: AppShellPresentation? {
        didSet {
            if presentation != oldValue { updateReviewVisibility() }
        }
    }

    private func updateReviewVisibility() {
        yearInReviewOpening?.setCovered(selectedTab != .stats || presentation != nil)
    }
    @Published private(set) var context: MovieRatingWriteContext?
    @Published private(set) var discoverFocusRequestID: UUID?
    @Published private(set) var libraryNavigationRequest: MovieLibraryNavigationRequest?
    @Published private(set) var statsScrollRequest: AppStatisticsScrollRequest?
    @Published private(set) var pendingIntent: AppShellNavigationCommand?
    @Published var feedbackMessage: String?
    @Published var pendingActivityFeedback: ActivityFeedback?

    var movieSelection: AppMovieSelection? { moviesPath.last }

    /// Even A -> B -> A receives a new activation and loses the earlier targets.
    /// Neutral feature preferences and the selected main section remain owned by their views.
    func activate(context nextContext: MovieRatingWriteContext) {
        guard context != nextContext else { return }
        context = nextContext
        clubPath.removeAll()
        resetMovieNavigation()
        statsPath = NavigationPath()
        settingsPath.removeAll()
        presentation = nil
        discoverFocusRequestID = nil
        libraryNavigationRequest = nil
        statsScrollRequest = nil
        pendingIntent = nil
        feedbackMessage = nil
    }

    /// UI fixtures and feature callbacks enter the same shell handoff path.
    func request(_ intent: AppNavigationIntent) {
        guard let context else { return }
        pendingIntent = AppShellNavigationCommand(intent: intent, context: context)
    }

    func acknowledge(commandID: UUID) {
        guard pendingIntent?.id == commandID else { return }
        pendingIntent = nil
    }

    /// Call after presentation handoff; stale delayed work has no authority here.
    @discardableResult
    func apply(_ intent: AppNavigationIntent, context capturedContext: MovieRatingWriteContext) -> Bool {
        guard context == capturedContext else { return false }
        switch intent {
        case .settings:
            selectedTab = .settings
        case .club:
            // Home commands must first pass the live projection admission gate.
            return false
        case .calendar:
            selectedTab = .club
            clubPath = [.calendar]
        case .roulette:
            selectedTab = .club
            clubPath = [.roulette]
        case .polls:
            selectedTab = .club
            clubPath = [.polls]
        case .activity:
            selectedTab = .club
            clubPath = [.activity]
        case .pendingMovieNightResponses:
            selectedTab = .club
            clubPath = [.pendingMovieNightResponses]
        case .ratingDrafts:
            selectedTab = .club
            clubPath = [.ratingDrafts]
        case .movieNight(let id):
            selectedTab = .club
            let destination = AppClubDestination.movieNight(AppMovieNightSelection(eventID: id, context: capturedContext))
            if clubPath.last == .pendingMovieNightResponses {
                clubPath.append(destination)
            } else {
                clubPath = [destination]
            }
        case .discover(let focusSearch):
            selectedTab = .discover
            if focusSearch { discoverFocusRequestID = UUID() }
        case .moviesMissingOwnRatings:
            selectedTab = .movies
            resetMovieNavigation()
            libraryNavigationRequest = MovieLibraryNavigationRequest(context: capturedContext)
        case .movie(let id):
            selectedTab = .movies
            showMovie(AppMovieSelection(movieID: id, context: capturedContext))
        case .rating(let request):
            guard request.writeContext == capturedContext else { return false }
            presentation = .rating(request)
        case .statistics(let destination):
            selectedTab = .stats
            switch destination {
            case .overview, .tasteDynamics:
                statsPath = NavigationPath()
                statsScrollRequest = AppStatisticsScrollRequest(target: destination, context: capturedContext)
            case .timeline, .goals:
                statsPath = NavigationPath([destination])
            case .yearInReview(let id):
                yearInReviewOpening?.close()
                yearInReviewOpening = YearInReviewOpening(id: id, context: capturedContext)
                updateReviewVisibility()
                statsPath = NavigationPath([destination])
            }
        }
        return true
    }
}

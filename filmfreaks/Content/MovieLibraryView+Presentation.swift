internal import SwiftUI

extension MovieLibraryView {
    var syncStatus: CloudSyncStatusSummary {
        CloudSyncStatusSummary.make(
            isMovieSyncing: movieStore.isSyncing,
            moviePendingCount: movieStore.pendingCloudChangesCount,
            movieError: movieStore.lastCloudSyncError,
            movieLastSyncAt: movieStore.lastCloudSyncAt,
            isMemberSyncing: userStore.isSyncing,
            memberPendingCount: userStore.pendingCloudChangesCount,
            memberError: userStore.lastCloudSyncErrorMessage,
            memberLastSyncAt: userStore.lastCloudSyncSuccessAt
        )
    }

    var shouldShowListSearchBar: Bool {
        guard hasAnyMoviesInCurrentGroup else { return false }
        switch selectedMode {
        case .watched:
            return !movieStore.movies.isEmpty
        case .backlog:
            return !movieStore.backlogMovies.isEmpty
        }
    }

    var listSearchPlaceholder: String {
        "In \(selectedMode.rawValue) suchen"
    }

    var activeListSearchText: Binding<String> {
        Binding(
            get: {
                switch selectedMode {
                case .watched: return watchedSearchText
                case .backlog: return backlogSearchText
                }
            },
            set: { newValue in
                switch selectedMode {
                case .watched: watchedSearchText = newValue
                case .backlog: backlogSearchText = newValue
                }
            }
        )
    }

    func activeScrollPositionID(holdingBacklog: Bool) -> Binding<UUID?> {
        let mode = selectedMode
        let context = movieStore.ratingWriteContext
        return Binding(
            get: { mode == .watched ? watchedScrollPositionID : backlogScrollPositionID },
            set: { movieID in
                guard mode == selectedMode, context == movieStore.ratingWriteContext else { return }
                if mode == .watched {
                    watchedScrollPositionID = movieID
                } else if !holdingBacklog {
                    // A loading row has no movie ID. Retain the last real anchor.
                    backlogScrollPositionID = movieID
                }
            }
        )
    }

    var filterLabelText: String {
        currentPersonFilter?.name ?? "Alle"
    }

    var filterHintText: String? {
        guard filterByUser != nil else { return nil }
        if selectedMode == .watched {
            return "Filter zeigt nur Filme, in denen diese Person bewertet hat."
        } else {
            return "Filter zeigt nur Filme, die von dieser Person vorgeschlagen wurden."
        }
    }

    var selectedViewStyle: MovieViewStyle {
        MovieViewStyle(rawValue: viewStyleRaw) ?? .cards
    }

    // MARK: - Total count (stable, not filtered)

    var selectedModeTotalCount: Int {
        switch selectedMode {
        case .watched:
            return movieStore.movies.count
        case .backlog:
            return movieStore.backlogMovies.count
        }
    }

}

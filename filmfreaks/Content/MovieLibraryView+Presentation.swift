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

    var activeScrollPositionID: Binding<UUID?> {
        Binding(
            get: { selectedMode == .watched ? watchedScrollPositionID : backlogScrollPositionID },
            set: { movieID in
                if selectedMode == .watched {
                    watchedScrollPositionID = movieID
                } else {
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

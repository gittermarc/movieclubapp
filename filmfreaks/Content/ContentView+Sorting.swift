internal import SwiftUI

extension MovieLibraryView {
    var activeBacklogTaste: ContentBacklogTaste? {
        guard selectedMode == .backlog, clubOrderContext == movieStore.ratingWriteContext else { return nil }
        return ContentBacklogTaste.capture(movies: movieStore, users: userStore)
    }

    var clubOrderBinding: Binding<Bool>? {
        guard selectedMode == .backlog else { return nil }
        let context = movieStore.ratingWriteContext
        return Binding(
            get: { clubOrderContext == context },
            set: { active in
                guard selectedMode == .backlog, movieStore.ratingWriteContext == context else { return }
                clubOrderContext = active ? context : nil
            }
        )
    }

    /// Each list owns its last choice; changing mode only changes this binding.
    var activeSort: Binding<MovieSortOption> {
        let mode = selectedMode
        let context = movieStore.ratingWriteContext
        return Binding(
            get: { selectedMode == .watched ? watchedSort : backlogSort },
            set: { option in
                guard selectedMode == mode, movieStore.ratingWriteContext == context else { return }
                if selectedMode == .watched {
                    watchedSort = option
                } else {
                    // Even selecting the very same sort is an explicit exit.
                    clubOrderContext = nil
                    backlogSort = option
                }
            }
        )
    }
}

internal import SwiftUI

extension MovieLibraryView {
    /// Each list owns its last choice; changing mode only changes this binding.
    var activeSort: Binding<MovieSortOption> {
        Binding(
            get: { selectedMode == .watched ? watchedSort : backlogSort },
            set: { option in
                if selectedMode == .watched {
                    watchedSort = option
                } else {
                    backlogSort = option
                }
            }
        )
    }
}

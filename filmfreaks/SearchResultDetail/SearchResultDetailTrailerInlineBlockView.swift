internal import SwiftUI

/// Search and collection details keep the same accessible trailer controls.
struct SearchResultDetailTrailerInlineBlockView: View {
    let previewURL: URL?
    let trailerWatchURL: URL?
    @Binding var isTrailerSafariShown: Bool

    var body: some View {
        MovieMetadataTrailerView(
            previewURL: previewURL,
            trailerWatchURL: trailerWatchURL,
            isTrailerSafariShown: $isTrailerSafariShown
        )
    }
}

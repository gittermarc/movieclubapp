internal import SwiftUI

struct MovieDetailTrailerSectionView: View {
    let movie: Movie
    let trailerKey: String
    let previewURL: URL?
    let trailerWatchURL: URL?
    @Binding var isTrailerSafariShown: Bool

    var body: some View {
        MovieMetadataTrailerView(
            previewURL: previewURL ?? movie.posterURL,
            trailerWatchURL: trailerWatchURL,
            isTrailerSafariShown: $isTrailerSafariShown
        )
    }
}

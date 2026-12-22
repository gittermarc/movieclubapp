internal import SwiftUI

struct ContentCompactMovieRowView: View {
    let movie: Movie
    var ownRatingStatus: ContentOwnRatingStatus = .unavailable

    var body: some View {
        ContentLibraryRow(movie: movie, status: ownRatingStatus, compact: true)
    }
}

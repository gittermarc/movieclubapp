internal import SwiftUI

struct MovieDetailFilmInfoSectionView: View {
    let movie: Movie
    let runtimeText: String?
    let genreNames: [String]
    let director: String?
    let castList: [TMDbCast]
    let keywordNames: [String]
    let trailerKey: String?
    let trailerPreviewURL: URL?
    let trailerWatchURL: URL?
    @Binding var selectedPerson: SelectedPerson?
    @Binding var isTrailerSafariShown: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            MovieMetadataCoreInfoSectionView(
                runtimeText: runtimeText, genreNames: genreNames, director: director
            )
            MovieMetadataCastSectionView(castList: castList) { id, name, role in
                selectedPerson = SelectedPerson(id: id, name: name, subtitle: role)
            }
            MovieMetadataKeywordsDisclosureView(keywordNames: keywordNames)
        }
    }
}

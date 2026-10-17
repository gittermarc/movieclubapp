internal import SwiftUI

struct SearchResultDetailFilmInfoSectionView: View {
    let runtimeText: String?
    let genreNames: [String]
    let director: String?
    var onTapDirector: (() -> Void)? = nil

    var body: some View {
        MovieMetadataCoreInfoSectionView(
            runtimeText: runtimeText,
            genreNames: genreNames,
            director: director,
            onTapDirector: onTapDirector
        )
    }
}

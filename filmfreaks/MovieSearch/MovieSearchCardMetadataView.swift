internal import SwiftUI

struct MovieSearchCardMetadataView: View {
    let result: TMDbMovieResult
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if displaySettings.showMovieYearInLists,
               let date = result.release_date, date.count >= 4 {
                Text(String(date.prefix(4)))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Text("TMDb: \(result.vote_average.formatted(.number.precision(.fractionLength(1)))) / 10")
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel("TMDb-Bewertung: \(result.vote_average.formatted(.number.precision(.fractionLength(1)))) von 10")
        }
    }
}

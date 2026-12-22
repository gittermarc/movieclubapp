//
//  MovieDetailRatingsLockedCardView.swift
//  filmfreaks
//
//  Backlog-only rating state without exposing rating spoilers.
//

internal import SwiftUI

struct MovieDetailRatingsLockedCardView: View {
    @MovieDetailTheme private var theme
    @Environment(\.dynamicTypeSize) private var typeSize
    let movieTitle: String

    var body: some View {
        MovieDetailSectionCard(title: "Bewertungen") {
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
            layout {
                Image(systemName: "eye.slash.fill")
                    .font(.title3)
                    .foregroundStyle(theme.metadata)
                    .frame(width: 34, height: 34)
                    .background(theme.palette?.inset ?? Color.secondary.opacity(0.10), in: Circle())
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 5) {
                    Text("Bewertungen nach dem Film")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.text)

                    Text("Bewertungen und die Gruppenwertung werden freigeschaltet, sobald \(movieTitle) als gesehen markiert wurde.")
                        .font(.subheadline)
                        .foregroundStyle(theme.metadata)

                    Text("Markiere den Film im Bereich Backlog als gesehen, wenn ihr ihn geschaut habt.")
                        .font(.caption)
                        .foregroundStyle(theme.metadata)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

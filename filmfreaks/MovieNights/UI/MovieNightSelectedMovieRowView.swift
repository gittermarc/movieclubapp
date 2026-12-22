//
//  MovieNightSelectedMovieRowView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 13.02.26.
//

internal import SwiftUI

/// Compact row that shows the currently selected movie for a proposal.
struct MovieNightSelectedMovieRowView: View {
    @MovieNightTheme private var theme
    @Environment(\.dynamicTypeSize) private var textSize
    let movie: MovieNightMovieRef
    var onClear: (() -> Void)? = nil

    private var layout: AnyLayout {
        textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 12))
    }

    var body: some View {
        layout {
            GoalPosterTileView(posterURL: movie.posterURL, size: .init(width: 44, height: 66), cornerRadius: 10)

            VStack(alignment: .leading, spacing: 2) {
                Text(movie.title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(theme.text)
                    .fixedSize(horizontal: false, vertical: true)

                Text(movie.year)
                    .font(.footnote)
                    .foregroundStyle(theme.metadata)
            }

            if !textSize.isAccessibilitySize { Spacer(minLength: 10) }

            if let onClear {
                Button(role: .destructive) {
                    onClear()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .symbolRenderingMode(theme.palette == nil ? .hierarchical : .monochrome)
                        .imageScale(.large)
                        .foregroundStyle(theme.metadata)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Filmauswahl entfernen")
            }
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    MovieNightSelectedMovieRowView(
        movie: MovieNightMovieRef(
            movieId: UUID(),
            title: "The Big Lebowski",
            year: "1998",
            posterPath: nil,
            tmdbId: nil
        ),
        onClear: {}
    )
}

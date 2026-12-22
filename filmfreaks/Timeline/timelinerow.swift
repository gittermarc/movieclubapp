//
//  timelinerow.swift
//  filmfreaks
//

internal import SwiftUI

struct TimelineRowView: View {
    @MovieDetailTheme private var theme

    let movie: Movie
    let destination: TimelineMovieDestination

    let cardAspectRatio: CGFloat
    let parallaxStrength: CGFloat
    let parallaxClamp: CGFloat

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            timelineMarker

            NavigationLink(value: destination) {
                TimelinePosterCardView(
                    movie: movie,
                    cardAspectRatio: cardAspectRatio,
                    parallaxStrength: parallaxStrength,
                    parallaxClamp: parallaxClamp
                )
            }
            .buttonStyle(.plain)
        }
    }

    private var timelineMarker: some View {
        VStack(spacing: 0) {
            Circle()
                .fill(theme.palette?.accent ?? .accentColor)
                .frame(width: 10, height: 10)
                .overlay(
                    Circle()
                        .strokeBorder(theme.palette?.canvas ?? Color(.systemBackground), lineWidth: 2)
                )
                .padding(.top, 18)

            Rectangle()
                .fill(theme.palette?.separator ?? Color.gray.opacity(0.25))
                .frame(width: 2)
                .frame(maxHeight: .infinity)
                .padding(.top, 4)
        }
        .frame(width: 16)
        .accessibilityHidden(true)
    }
}

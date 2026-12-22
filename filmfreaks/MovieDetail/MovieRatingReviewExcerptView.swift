//
//  MovieRatingReviewExcerptView.swift
//  filmfreaks
//
//  Compact, tappable preview for a member's full review.
//

internal import SwiftUI

struct MovieRatingReviewExcerptView: View {
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility
    @MovieDetailTheme private var theme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let ratingID: UUID
    let reviewerName: String
    let comment: String
    let tintColor: Color
    let transitionNamespace: Namespace.ID

    var body: some View {
        if accessibility.reduceMotion {
            reviewLink
        } else {
            reviewLink.matchedTransitionSource(id: ratingID, in: transitionNamespace)
        }
    }

    private var reviewLink: some View {
        NavigationLink(value: MovieRatingReviewRoute(ratingID: ratingID)) {
            VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                HStack(alignment: .top, spacing: displaySettings.metrics.cardInnerSpacing) {
                    if !dynamicTypeSize.isAccessibilitySize {
                        Image(systemName: "quote.opening")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(theme.palette?.accent ?? tintColor)
                            .frame(width: 28, height: 28)
                            .background(theme.palette?.softAccent ?? tintColor.opacity(0.14), in: Circle())
                            .accessibilityHidden(true)
                    }

                    Text("Rezension")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(theme.metadata)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: 8)

                    Image(systemName: "arrow.up.right")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(theme.palette?.accent ?? tintColor)
                        .accessibilityHidden(true)
                }

                Text(comment)
                    .font(.subheadline)
                    .foregroundStyle(theme.text)
                    .lineSpacing(3)
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? 8 : 4)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)

                HStack(spacing: 5) {
                    Text("Ganze Rezension lesen")
                        .font(.caption.weight(.bold))
                        .fixedSize(horizontal: false, vertical: true)

                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.bold))
                        .accessibilityHidden(true)
                }
                .foregroundStyle(theme.palette?.accent ?? tintColor)
            }
            .padding(displaySettings.metrics.cardPadding + 4)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .fontDesign(displaySettings.preferredFontDesign)
            .contentShape(cardShape)
            .modifier(MovieRatingCardFrame(tint: tintColor, radius: displaySettings.cardCornerRadius, inset: true))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Ganze Rezension von \(reviewerName) lesen")
        .accessibilityHint("Öffnet die vollständige Rezension.")
    }

    private var cardShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius, style: .continuous)
    }
}

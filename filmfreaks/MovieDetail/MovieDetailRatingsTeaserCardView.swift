//
//  MovieDetailRatingsTeaserCardView.swift
//  filmfreaks
//
//  Extracted from MovieDetailView.swift.
//

internal import SwiftUI

struct MovieDetailRatingsTeaserCardView: View {
    @MovieDetailTheme private var theme
    @MovieRatingScoreStyle private var scoreStyle
    @Environment(\.dynamicTypeSize) private var textSize
    let averageRating: Double?
    let averageFazit: Double?
    let ratingsCount: Int
    let selectedUser: User?
    let members: [User]
    let groupId: String?
    let hasPendingChanges: Bool
    let ratingsPreview: [Rating]
    let tintSoftBackground: Color
    let onTap: () -> Void

    private var ratingsCountText: String {
        "\(ratingsCount) \(ratingsCount == 1 ? "Bewertung" : "Bewertungen")"
    }

    var body: some View {
        let row = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 8))
        return Button {
            onTap()
        } label: {
            MovieDetailSectionCard(title: "Bewertungen") {
                VStack(alignment: .leading, spacing: 10) {

                    row {
                        if let avg = averageRating {
                            Text(String(format: "Ø %.1f / 10", avg))
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .foregroundStyle(theme.palette?.accent ?? .primary)
                                .background(theme.palette?.softAccent ?? tintSoftBackground)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        } else {
                            Text(MovieRatingPresentation.missingCriteriaText(ratingsCount: ratingsCount))
                                .font(.subheadline)
                                .foregroundStyle(theme.metadata)
                        }

                        if let f = averageFazit, f > 0 {
                            let pair = scoreStyle.badge(
                                color: MovieRatingFazitScale.color(for: Int(f.rounded())), selected: true
                            )

                            Text(String(format: "Fazit Ø %.1f", f))
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .foregroundStyle(pair.foreground)
                                .background(pair.fill)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }

                        if !textSize.isAccessibilitySize { Spacer(minLength: 0) }

                        Image(systemName: "chevron.right")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(theme.metadata)
                    }

                    row {
                        Image(systemName: "person.2.fill")
                            .foregroundStyle(theme.metadata)

                        Text(ratingsCountText)
                            .font(.subheadline)
                            .foregroundStyle(theme.metadata)

                        if !textSize.isAccessibilitySize { Spacer(minLength: 0) }

                        if let selectedUser {
                            MemberAvatarView(
                                member: selectedUser,
                                groupId: groupId,
                                size: 22
                            )

                            Text("Als: \(selectedUser.name)")
                                .font(.caption)
                                .foregroundStyle(theme.metadata)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    if hasPendingChanges {
                        HStack(spacing: 8) {
                            Image(systemName: "square.and.pencil")
                                .foregroundStyle(theme.metadata)
                            Text("Lokaler Bewertungsentwurf")
                                .font(.caption)
                                .foregroundStyle(theme.metadata)
                        }
                    }

                    if !ratingsPreview.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(ratingsPreview) { rating in
                                row {
                                    MemberAvatarView(
                                        member: MemberAvatarResolver.member(for: rating, in: members),
                                        fallbackName: rating.reviewerName,
                                        groupId: groupId,
                                        size: 28
                                    )

                                    Text(rating.reviewerName)
                                        .font(.subheadline.weight(.semibold))
                                        .fixedSize(horizontal: false, vertical: true)

                                    if !textSize.isAccessibilitySize { Spacer(minLength: 0) }

                                    Text(MovieRatingPresentation.scoreText(rating.averageScoreNormalizedTo10))
                                        .font(.caption.weight(.semibold))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(theme.palette?.inset ?? Color.gray.opacity(0.10))
                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                }
                            }
                        }
                    } else {
                        Text("Tippe hier, um eine Bewertung abzugeben.")
                            .font(.caption)
                            .foregroundStyle(theme.metadata)
                    }
                }
            }
        }
        .buttonStyle(.plain)
        .foregroundStyle(theme.text)
    }
}

#Preview {
    MovieDetailRatingsTeaserCardView(
        averageRating: 7.8,
        averageFazit: 8.2,
        ratingsCount: 2,
        selectedUser: sampleUsers.first,
        members: sampleUsers,
        groupId: "preview-group",
        hasPendingChanges: true,
        ratingsPreview: [
            Rating(reviewerName: "Marc", scores: [.action: 3, .suspense: 2], comment: nil, fazitScore: 9),
            Rating(reviewerName: "Claudia", scores: [.emotion: 3, .music: 2], comment: nil, fazitScore: 8)
        ],
        tintSoftBackground: Color.gray.opacity(0.12),
        onTap: {}
    )
    .padding()
    .environmentObject(DisplaySettings())
}

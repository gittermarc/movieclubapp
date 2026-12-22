//
//  MovieDetailRatingsListSection.swift
//  filmfreaks
//
//  Extracted from MovieDetailView.swift.
//

internal import SwiftUI

struct MovieDetailRatingsListSection: View {

    @EnvironmentObject private var displaySettings: DisplaySettings
    @EnvironmentObject private var userStore: UserStore
    @MovieDetailTheme private var theme
    let ratings: [Rating]
    let selectedUserID: UUID?
    let selectedUserName: String?
    let reviewTransitionNamespace: Namespace.ID

    private var summary: MovieRatingGroupSummary {
        MovieRatingGroupSummary(ratings: ratings)
    }

    private var orderedRatings: [Rating] {
        MovieRatingPresentation.orderedRatings(
            ratings,
            selectedUserID: selectedUserID,
            selectedUserName: selectedUserName,
            members: userStore.users
        )
    }

    var body: some View {
        if ratings.isEmpty {
            ContentUnavailableView {
                Label("Noch keine Bewertungen", systemImage: "person.2.slash")
                    .foregroundStyle(theme.text)
            } description: {
                Text("Sobald jemand den Film bewertet, erscheint die Gruppenwertung hier.")
                    .foregroundStyle(theme.metadata)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        } else {
            VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing) {
                MovieRatingsGroupSummaryCard(
                    summary: summary,
                    tintColor: theme.palette?.accent ?? displaySettings.tintColor
                )

                ForEach(orderedRatings) { rating in
                    MovieRatingMemberCard(
                        rating: rating,
                        member: MemberAvatarResolver.member(for: rating, in: userStore.users),
                        groupId: userStore.currentGroupId,
                        isCurrentUser: MovieRatingPresentation.belongsToCurrentUser(
                            rating,
                            selectedUserID: selectedUserID,
                            selectedUserName: selectedUserName,
                            ratings: ratings,
                            members: userStore.users
                        ),
                        tintColor: theme.palette?.accent ?? displaySettings.tintColor,
                        reviewTransitionNamespace: reviewTransitionNamespace
                    )
                }
            }
        }
    }
}

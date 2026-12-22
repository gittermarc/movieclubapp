internal import SwiftUI

/// Shared author information; the visible name supplies the avatar's meaning.
struct MovieRatingReviewerIdentityView: View {
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @MovieDetailTheme private var theme

    let rating: Rating
    let member: User?
    let groupId: String?
    let isCurrentUser: Bool
    let tintColor: Color
    let avatarSize: CGFloat
    var showsReviewFallback = false

    var body: some View {
        identityLayout {
            MemberAvatarView(
                member: member,
                fallbackName: rating.reviewerName,
                groupId: groupId,
                size: avatarSize,
                tintColor: theme.palette?.accent ?? tintColor
            )
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing / 2) {
                Text(rating.reviewerName)
                    .font(showsReviewFallback ? .headline.weight(.bold) : .subheadline.weight(.bold))
                    .foregroundStyle(theme.text)
                    .fixedSize(horizontal: false, vertical: true)

                if isCurrentUser {
                    Text("Du")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(theme.palette?.selection.foreground ?? tintColor)
                        .padding(.horizontal, displaySettings.metrics.chipHorizontalPadding)
                        .padding(.vertical, displaySettings.metrics.chipVerticalPadding / 2)
                        .background(theme.palette?.selection.fill ?? tintColor.opacity(0.12), in: Capsule())
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let updatedAt = rating.updatedAt {
                    Text("Aktualisiert \(updatedAt, format: .dateTime.day().month(.abbreviated).year())")
                        .font(.caption2)
                        .foregroundStyle(theme.metadata)
                        .fixedSize(horizontal: false, vertical: true)
                } else if showsReviewFallback {
                    Text("Mitgliedsrezension")
                        .font(.caption)
                        .foregroundStyle(theme.metadata)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .accessibilityElement(children: .combine)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var identityLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing))
            : AnyLayout(HStackLayout(alignment: .top, spacing: displaySettings.metrics.rowHStackSpacing))
    }
}

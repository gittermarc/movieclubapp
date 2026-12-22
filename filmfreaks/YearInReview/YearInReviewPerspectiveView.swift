import Foundation
internal import SwiftUI

struct YearInReviewPerspectiveView: View {
    let profile: YearInReviewProfile?
    let selection: YearInReviewPerspective
    let choose: (YearInReviewPerspective) -> Void
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.layoutDirection) private var direction
    @ScaledMetric(relativeTo: .subheadline) private var minimumWidth: CGFloat = 135

    var body: some View {
        if let profile {
            StatsMetricGrid(minimumColumnWidth: minimumWidth,
                            spacing: displaySettings.metrics.cardInnerSpacing,
                            forceSingleColumn: textSize.isAccessibilitySize, direction: direction) {
                button(.club, title: "Unser Jahr", id: "club")
                button(.personal, title: "Mein Jahr", id: "personal")
            }
            Text(verbatim: "Profil · \(profile.name)")
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("yearInReview.profile")
                .yearInReviewFootprint(.profile)
        } else {
            Text("Für „Mein Jahr“ wähle unter „Mehr“ im Menü „Mitglieder & Profil“ dein Profil aus.")
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("yearInReview.noProfile")
        }
    }

    private func button(_ item: YearInReviewPerspective, title: String, id: String) -> some View {
        let active = selection == item
        return Button {
            choose(item)
        } label: {
            HStack(spacing: 4) {
                if active {
                    Image(systemName: "checkmark")
                        .accessibilityHidden(true)
                }
                Text(verbatim: title)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .font(.subheadline.weight(active ? .bold : .regular))
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .modifier(YearInReviewChoice(selected: active))
        .accessibilityLabel(Text(verbatim: title))
        .accessibilityAddTraits(active ? .isSelected : [])
        .accessibilityIdentifier("yearInReview.\(id)")
        .yearInReviewFootprint(item == .club ? .club : .personal)
    }
}

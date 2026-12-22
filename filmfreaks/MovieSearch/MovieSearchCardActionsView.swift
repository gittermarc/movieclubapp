internal import SwiftUI

/// Presentation only. Mutations are callbacks into the existing context gate.
struct MovieSearchCardActionsView: View {
    @MovieSearchTheme private var theme
    let result: TMDbMovieResult
    let membership: MovieSearchMembershipState
    let onOpenDetail: () -> Void
    let onAddToWatched: () -> Void
    let onAddToBacklog: () -> Void
    var identifierPrefix = "discover.movie"
    var onMoreLikeThis: (() -> Void)? = nil
    var onHide: (() -> Void)? = nil

    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.layoutDirection) private var direction
    @Environment(\.isEnabled) private var enabled
    @ScaledMetric(relativeTo: .footnote) private var primaryWidth: CGFloat = 82
    @MovieDetailAccessibility private var accessibility
    var appearance = AppearancePaletteReader()

    var body: some View {
        let layout = onMoreLikeThis == nil && !dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(HStackLayout(alignment: .center, spacing: 4))
            : AnyLayout(MovieSearchAdaptiveRow(primaryMinimum: primaryWidth, spacing: 4,
                forceVertical: dynamicTypeSize.isAccessibilitySize, direction: direction))
        layout {
            Button(action: onAddToBacklog) {
                if let state = membership.badgeState {
                    MovieMembershipBadgeView(state: state, title: backlogTitle)
                        .frame(minWidth: 44, maxWidth: .infinity, minHeight: 44, alignment: .leading)
                } else {
                    addLabel
                }
            }
            .buttonStyle(.plain)
            .disabled(membership.isKnown)
            .accessibilityLabel("\(backlogTitle): \(result.title)")
            .accessibilityIdentifier("\(identifierPrefix).\(result.id).backlog")
            .recommendationFootprint(.searchBacklog)
            menu
        }
    }

    private var addLabel: some View {
        let palette = appearance.customPalette(for: displaySettings)
        let colors = palette?.actionColors(.secondary, enabled: enabled)
        let border = accessibility.increasedContrast ? Color.primary : displaySettings.tintStroke
        let ink = accessibility.increasedContrast ? Color.primary : displaySettings.tintColor
        let shape = RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius)
        return Label(backlogTitle, systemImage: "text.badge.plus")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(colors?.foreground ?? ink)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, displaySettings.metrics.chipHorizontalPadding)
            .padding(.vertical, 4)
            .frame(minWidth: 44, maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
            .background(colors?.fill ?? Color(.tertiarySystemBackground), in: shape)
            .overlay {
                shape.strokeBorder(palette?.controlOutline ?? border,
                    lineWidth: accessibility.increasedContrast ? 2 : 1)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
    }

    private var backlogTitle: String {
        if membership.isInWatched { return "In „Gesehen“" }
        return membership.badgeState?.title ?? "Zum Backlog"
    }

    private var menu: some View {
        Menu {
            Button(action: onOpenDetail) {
                Label("Details & Trailer", systemImage: "info.circle")
            }
            if let onMoreLikeThis {
                Button(action: onMoreLikeThis) {
                    Label("Mehr wie dieser Film", systemImage: "rectangle.stack")
                }
                .accessibilityIdentifier("discover.club.\(result.id).more")
            }
            Button(action: onAddToWatched) {
                Label(membership.isInWatched ? "Schon in „Gesehen“" : "Zu „Gesehen“ hinzufügen",
                      systemImage: "checkmark.circle")
            }
            .disabled(membership.isInWatched)
            if let onHide, !membership.isKnown {
                MovieFeedbackHideMenuItem(movieID: result.id, perform: onHide)
            }
        } label: {
            Image(systemName: "ellipsis")
                .foregroundStyle(theme.action)
                .font(.body.weight(.semibold))
                .frame(minWidth: 44, minHeight: 44)
                .searchControl(displaySettings, standard: .clear)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Weitere Aktionen für \(result.title)")
        .accessibilityIdentifier("\(identifierPrefix).\(result.id).menu")
        .recommendationFootprint(.searchMenu)
    }
}

extension MovieSearchMembershipState {
    /// Unknown results keep their active add button. The search owner resolves
    /// membership, including the existing watched-first precedence.
    var badgeState: MovieMetadataMembershipState? {
        if isInWatched { return .watched }
        return isInBacklog ? .backlog : nil
    }
}

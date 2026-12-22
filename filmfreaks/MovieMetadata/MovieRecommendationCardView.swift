//
//  MovieRecommendationCardView.swift
//  filmfreaks
//

internal import SwiftUI

struct MovieRecommendationCardView: View {
    @MovieDetailTheme private var theme
    @MovieDetailAccessibility private var accessibility
    @Environment(\.dynamicTypeSize) private var textSize
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.displayScale) private var displayScale
    @Environment(\.posterImageScope) private var scope

    let title: String
    let yearText: String?
    let ratingText: String?
    let posterURL: URL?
    let backdropURL: URL?
    let membershipState: MovieMetadataMembershipState
    var showsMembershipBadge: Bool = true
    let isCurrent: Bool
    let onOpenDetail: () -> Void
    let onAddToBacklog: (() -> Void)?
    var hideAction: HideAction? = nil

    struct HideAction {
        let movieID: Int
        let perform: @MainActor () -> Void
    }

    private let cardWidth: CGFloat = 148
    private let posterHeight: CGFloat = 204

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button(action: onOpenDetail) {
                poster
                    .frame(width: cardWidth, height: posterHeight)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay {
                        if isCurrent {
                            RoundedRectangle(cornerRadius: 14)
                                .strokeBorder(theme.palette?.controlOutline ?? Color.accentColor, lineWidth: 2)
                                .allowsHitTesting(false)
                                .accessibilityHidden(true)
                        }
                    }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(verbatim: title))
            .recommendationFootprint(.detailOpen)

            if showsMembershipBadge {
                MovieMembershipBadgeView(state: membershipState)
            }

            Text(title)
                .foregroundStyle(theme.text)
                .font(.footnote.weight(.semibold))
                .lineLimit(theme.palette == nil && !textSize.isAccessibilitySize ? 2 : nil)
                .fixedSize(horizontal: false, vertical: true)
                .recommendationFootprint(.detailTitle)

            let metrics = textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(spacing: 8))
            metrics {
                if let yearText {
                    Text(yearText)
                }

                if let ratingText {
                    Label(ratingText, systemImage: "star.fill")
                        .labelStyle(.titleAndIcon)
                }
            }
            .font(.caption2)
            .foregroundStyle(theme.metadata)

            if let hideAction {
                Menu {
                    MovieFeedbackHideMenuItem(movieID: hideAction.movieID, perform: hideAction.perform)
                } label: {
                    Label("Vorschlag", systemImage: "ellipsis.circle")
                        .foregroundStyle(theme.palette.map { AnyShapeStyle($0.accent) } ?? AnyShapeStyle(.tint))
                        .font(.caption.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Aktionen für den Vorschlag \(title)")
                .accessibilityIdentifier("recommendations.menu.\(hideAction.movieID)")
                .recommendationFootprint(.detailMenu)
            }

            if let onAddToBacklog, membershipState == .missing {
                Button(action: onAddToBacklog) {
                    Label("Backlog", systemImage: "tray.full.fill")
                        .font(.caption.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.vertical, 7)
                        .frame(minWidth: 44, maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                        .appearanceSoftLabel(displaySettings, standardFill: displaySettings.tint(0.14),
                                             standardInk: AnyShapeStyle(.tint))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                .recommendationFootprint(.detailBacklog)
            }
        }
        .padding(10)
        .frame(width: cardWidth + 20, alignment: .leading)
        .modifier(MovieDetailSurface(inset: true, radius: 18))
        .shadow(color: theme.palette == nil ? Color.black.opacity(0.05) : .clear, radius: 4, x: 0, y: 2)
    }

    @ViewBuilder
    private var poster: some View {
        if let posterURL {
            PreparedPosterImage(
                url: posterURL, pointSize: CGSize(width: cardWidth, height: posterHeight),
                transaction: Transaction(animation: accessibility.reduceMotion ? nil : .easeOut(duration: 0.25))
            ) { phase in
                switch phase {
                case .empty:
                    posterPlaceholder
                case .success(let image):
                    image
                        .renderingMode(.original)
                        .resizable()
                        .scaledToFill()
                        .transition(accessibility.reduceMotion ? .identity : .opacity)
                case .failure:
                    backdropFallback
                @unknown default:
                    posterPlaceholder
                }
            }
        } else {
            backdropFallback
        }
    }

    @ViewBuilder
    private var backdropFallback: some View {
        let scope = self.scope
        if let backdropURL {
            CachedAsyncImage(url: backdropURL,
                targetPixelSize: ImagePixelSize(
                    pointSize: CGSize(width: posterHeight * 16 / 9, height: posterHeight),
                    displayScale: displayScale), requestIdentity: scope?.identity,
                isRequestCurrent: { scope?.isCurrent() ?? true }) { phase in
                switch phase {
                case .empty:
                    posterPlaceholder
                case .success(let image):
                    image
                        .renderingMode(.original)
                        .resizable()
                        .scaledToFill()
                        .transition(accessibility.reduceMotion ? .identity : .opacity)
                case .failure:
                    posterPlaceholder
                @unknown default:
                    posterPlaceholder
                }
            }
        } else {
            posterPlaceholder
        }
    }

    private var posterPlaceholder: some View {
        RoundedRectangle(cornerRadius: 14)
            .fill(theme.palette?.softAccent ?? Color.gray.opacity(0.16))
            .overlay {
                Image(systemName: "film")
                    .font(.title2)
                    .foregroundStyle(theme.metadata)
            }
    }
}

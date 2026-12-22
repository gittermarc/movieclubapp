//
//  StatsView+Rows.swift
//  filmfreaks
//
//  Reusable row renderers used in multiple StatsView sheets/cards.
//

internal import SwiftUI

extension StatsView {

    private var movieRowLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 12))
    }

    @ViewBuilder
    func criticGapRow(_ entry: CriticGapEntry, kind: StatsCriticGapKind) -> some View {
        let hue: Color = kind == .groupHigher ? .green : .red
        let badgeBackground = statsTheme.badge(hue)
        let badgeForeground = statsTheme.deltaInk(hue)
        let deltaText = String(format: "%+.1f", entry.delta)

        movieRowLayout {
            if let url = entry.movie.posterURL {
                CachedAsyncImage(url: url) { phase in
                    switch phase {
                    case .empty:
                        Rectangle().foregroundStyle(statsTheme.palette?.inset ?? Color.gray.opacity(0.2))
                    case .success(let image):
                        image.resizable().scaledToFill()
                    case .failure:
                        Rectangle()
                            .foregroundStyle(statsTheme.palette?.inset ?? Color.gray.opacity(0.2))
                            .overlay { Image(systemName: "film") }
                    @unknown default:
                        Rectangle().foregroundStyle(statsTheme.palette?.inset ?? Color.gray.opacity(0.2))
                    }
                }
                .frame(width: 40, height: 60)
                .clipShape(RoundedRectangle(cornerRadius: 6))
            } else {
                Rectangle()
                    .foregroundStyle(statsTheme.palette?.inset ?? Color.gray.opacity(0.1))
                    .frame(width: 40, height: 60)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .overlay { Image(systemName: "film").foregroundStyle(statsTheme.metadata) }
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(entry.movie.title)
                    .font(.subheadline.weight(.semibold))

                StatsWrappingLayout(spacing: displaySettings.metrics.chipContentSpacing, direction: layoutDirection) {
                    Text(entry.movie.year)
                        .font(.caption)
                        .foregroundStyle(statsTheme.metadata)

                    if let dateText = entry.movie.watchedDateText {
                        Text("• \(dateText)")
                            .font(.caption)
                            .foregroundStyle(statsTheme.metadata)
                    }
                }
            }

            if !dynamicTypeSize.isAccessibilitySize { Spacer(minLength: 0) }

            VStack(alignment: .trailing, spacing: 6) {
                Text(deltaText)
                    .font(.headline.bold())
                    .monospacedDigit()
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(badgeBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .foregroundStyle(badgeForeground)

                StatsWrappingLayout(spacing: displaySettings.metrics.chipContentSpacing, direction: layoutDirection) {
                    Text(String(format: "Ihr %.1f", entry.groupAverage))
                        .font(.caption2.weight(.semibold))
                        .monospacedDigit()
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(statsTheme.palette?.softAccent ?? displaySettings.tintSoftBackground)
                        .clipShape(Capsule())

                    Text(String(format: "TMDb %.1f", entry.tmdbAverage))
                        .font(.caption2.weight(.semibold))
                        .monospacedDigit()
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(statsTheme.chip)
                        .clipShape(Capsule())
                }
            }
        }
        .foregroundStyle(statsTheme.text)
        .padding(.vertical, 4)
    }

    @ViewBuilder
    func movieRow(
        _ movie: Movie,
        trailingText: String? = nil,
        trailingBackground: Color? = nil,
        titleIdentifier: String? = nil
    ) -> some View {
        movieRowLayout {
            if let url = movie.posterURL {
                CachedAsyncImage(url: url) { phase in
                    switch phase {
                    case .empty:
                        Rectangle().foregroundStyle(statsTheme.palette?.inset ?? Color.gray.opacity(0.2))
                    case .success(let image):
                        image.resizable().scaledToFill()
                    case .failure:
                        Rectangle()
                            .foregroundStyle(statsTheme.palette?.inset ?? Color.gray.opacity(0.2))
                            .overlay { Image(systemName: "film") }
                    @unknown default:
                        Rectangle().foregroundStyle(statsTheme.palette?.inset ?? Color.gray.opacity(0.2))
                    }
                }
                .frame(width: 40, height: 60)
                .clipShape(RoundedRectangle(cornerRadius: 6))
            } else {
                Rectangle()
                    .foregroundStyle(statsTheme.palette?.inset ?? Color.gray.opacity(0.1))
                    .frame(width: 40, height: 60)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .overlay { Image(systemName: "film").foregroundStyle(statsTheme.metadata) }
            }

            VStack(alignment: .leading, spacing: 3) {
                let title = Text(movie.title).font(.subheadline.weight(.semibold))
                if let titleIdentifier {
                    title.accessibilityIdentifier(titleIdentifier)
                } else {
                    title
                }

                StatsWrappingLayout(spacing: displaySettings.metrics.chipContentSpacing, direction: layoutDirection) {
                    Text(movie.year).font(.caption).foregroundStyle(statsTheme.metadata)

                    if let dateText = movie.watchedDateText {
                        Text("• \(dateText)").font(.caption).foregroundStyle(statsTheme.metadata)
                    }

                    if let loc = movie.watchedLocation, !loc.isEmpty {
                        Text("• \(loc)").font(.caption).foregroundStyle(statsTheme.metadata)
                    }
                }

                if let sugg = movie.suggestedBy,
                   !sugg.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text("Vorgeschlagen von: \(sugg)")
                        .font(.caption2)
                        .foregroundStyle(statsTheme.metadata)
                }
            }

            if !dynamicTypeSize.isAccessibilitySize { Spacer(minLength: 0) }

            let badgeText: String? = {
                if let trailingText { return trailingText }
                let avg = displaySettings.showTMDbRatingsInLists
                ? movie.displayAverage(for: displaySettings.ratingDisplayMode)
                : movie.groupAverage(for: displaySettings.ratingDisplayMode)

                if let avg { return String(format: "%.1f", avg) }
                return nil
            }()

            if let badgeText {
                Text(badgeText)
                    .font(.caption.bold())
                    .monospacedDigit()
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .background(trailingBackground ?? statsTheme.palette?.softAccent ?? displaySettings.tintSoftBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .foregroundStyle(statsTheme.text)
        .padding(.vertical, 4)
    }
}

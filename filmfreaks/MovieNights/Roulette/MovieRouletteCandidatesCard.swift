//
//  MovieRouletteCandidatesCard.swift
//  filmfreaks
//
//  Created by Marc Fechner on 08.06.26.
//

import Foundation
internal import SwiftUI

struct MovieRouletteCandidatesCard: View {
    @MovieNightTheme private var theme
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.layoutDirection) private var direction
    @ObservedObject var viewModel: MovieRouletteViewModel

    let onManagePresets: () -> Void

    private var m: DisplaySettings.LayoutMetrics { displaySettings.metrics }

    var body: some View {
        if viewModel.candidates.isEmpty {
            emptyCard
        } else {
            populatedCard
        }
    }

    private var emptyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(viewModel.emptyStateTitle, systemImage: "film.stack")
                .font(.headline)

            Text(viewModel.emptyStateMessage)
                .font(.subheadline)
                .foregroundStyle(theme.metadata)
                .fixedSize(horizontal: false, vertical: true)

            if viewModel.selectedSource == .preset, viewModel.canManagePresets {
                Button {
                    onManagePresets()
                } label: {
                    Text("Auswahlen verwalten").frame(minHeight: 44)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .appearanceSecondaryAction(displaySettings)
            }
        }
        .padding(m.cardPadding + 2)
        .movieNightCardSurface()
    }

    private var populatedCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            MovieNightAdaptiveRow(primaryMinimum: 120, spacing: m.rowHStackSpacing,
                forceVertical: textSize.isAccessibilitySize, direction: direction) {
                Label(viewModel.selectedSource == .preset ? "In Auswahl" : "Im Topf", systemImage: "movieclapper")
                    .font(.headline)

                Text(viewModel.candidateCountText)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(theme.metadata)
            }

            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: m.rowHStackSpacing) {
                    ForEach(Array(viewModel.candidates.prefix(10))) { candidate in
                        HStack(alignment: .top, spacing: m.rowHStackSpacing) {
                            GoalPosterTileView(posterURL: candidate.posterURL, size: CGSize(width: 58, height: 87),
                                cornerRadius: displaySettings.cardCornerRadius)
                            Text("\(candidate.title) · \(candidate.year)")
                                .font(.subheadline)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            } else { candidatePosterRow }

            let previewTitles = candidatePreviewText(from: viewModel.candidates)
            if previewTitles.isEmpty == false {
                Text(previewTitles)
                    .font(.footnote)
                    .foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(m.cardPadding + 2)
        .movieNightCardSurface()
    }

    private var candidatePosterRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(Array(viewModel.candidates.prefix(10))) { candidate in
                    VStack(alignment: .leading, spacing: 6) {
                        GoalPosterTileView(
                            posterURL: candidate.posterURL,
                            size: .init(width: 78, height: 117),
                            cornerRadius: displaySettings.cardCornerRadius
                        )
                        Text(candidate.title)
                            .font(.caption.weight(.semibold))
                            .lineLimit(2)
                            .frame(width: 78, alignment: .leading)
                    }
                    .frame(width: 78, alignment: .leading)
                }
            }
            .padding(.vertical, 2)
        }
    }

    private func candidatePreviewText(from candidates: [MovieRouletteCandidate]) -> String {
        let previewTitles = candidates.prefix(4).map(\.title)
        guard previewTitles.isEmpty == false else { return "" }

        let joined = ListFormatter.localizedString(byJoining: previewTitles)
        let remainingCount = candidates.count - previewTitles.count
        if remainingCount > 0 {
            return "Zum Beispiel: \(joined) und \(remainingCount) weitere."
        }
        return "Im Rennen: \(joined)."
    }

}

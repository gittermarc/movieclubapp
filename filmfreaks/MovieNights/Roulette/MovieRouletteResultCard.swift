//
//  MovieRouletteResultCard.swift
//  filmfreaks
//
//  Created by Marc Fechner on 15.04.26.
//

internal import SwiftUI

struct MovieRouletteResultCard: View {
    @MovieNightTheme private var theme
    let candidate: MovieRouletteCandidate
    let sourceTitle: String
    let message: String
    let onSuggestMovieNight: () -> Void
    let onSpinAgain: () -> Void
    let onRemoveWinnerAndSpinAgain: (() -> Void)?

    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.layoutDirection) private var direction

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            MovieNightAdaptiveRow(primaryMinimum: 150, spacing: displaySettings.metrics.rowHStackSpacing,
                forceVertical: textSize.isAccessibilitySize, direction: direction) {
                Label {
                    Text("Gewinnerfilm")
                        .font(.headline)
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "sparkles")
                        .symbolRenderingMode(theme.palette == nil ? .hierarchical : .monochrome)
                        .foregroundStyle(theme.palette?.accent ?? displaySettings.tintColor)
                }

                Text(sourceTitle)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(theme.palette?.accent ?? displaySettings.tintColor)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background {
                        if let palette = theme.palette {
                            RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius, style: .continuous)
                                .fill(palette.softAccent)
                        } else {
                            Capsule(style: .circular).fill(displaySettings.tintColor.opacity(0.12))
                        }
                    }
            }

            MovieNightAdaptiveRow(primaryMinimum: 82, spacing: displaySettings.metrics.rowHStackSpacing,
                forceVertical: textSize.isAccessibilitySize, direction: direction) {
                GoalPosterTileView(
                    posterURL: candidate.posterURL,
                    size: .init(width: 82, height: 122),
                    cornerRadius: displaySettings.cardCornerRadius
                )
                .overlay(alignment: .bottomTrailing) {
                    if !textSize.isAccessibilitySize {
                        Text(candidate.year)
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .movieNightInsetSurface()
                            .padding(8)
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(candidate.title)
                        .font(.title3.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("movieNight.roulette.result.title")

                    if textSize.isAccessibilitySize {
                        Text(candidate.year).font(.subheadline).foregroundStyle(theme.metadata)
                    }

                    Text(message)
                        .font(.subheadline)
                        .foregroundStyle(theme.metadata)
                        .fixedSize(horizontal: false, vertical: true)
                }

            }

            Button {
                onSuggestMovieNight()
            } label: {
                Label("Als Filmabend vorschlagen", systemImage: "calendar.badge.plus")
                    .font(.body.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .appearancePrimaryAction(displaySettings)
            .tint(theme.palette?.accent ?? displaySettings.tintColor)
            .accessibilityIdentifier("movieNight.roulette.propose")

            MovieNightAdaptiveRow(primaryMinimum: 140, spacing: displaySettings.metrics.rowHStackSpacing,
                forceVertical: textSize.isAccessibilitySize, direction: direction) {
                Button {
                    onSpinAgain()
                } label: {
                    Label("Nochmal drehen", systemImage: "arrow.clockwise.circle")
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .appearanceSecondaryAction(displaySettings)
                .accessibilityIdentifier("movieNight.roulette.again")

                if let onRemoveWinnerAndSpinAgain {
                    Button(role: .destructive) {
                        onRemoveWinnerAndSpinAgain()
                    } label: {
                        Label("Gewinner raus", systemImage: "minus.circle")
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("movieNight.roulette.removeWinner")
                }
            }
        }
        .padding(displaySettings.metrics.cardPadding + 2)
        .movieNightCardSurface()
        .overlay { MovieRouletteWinnerOutline() }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("movieNight.roulette.result")
        .accessibilityValue(candidate.id.uuidString)
    }
}

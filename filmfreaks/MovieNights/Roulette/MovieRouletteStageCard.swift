//
//  MovieRouletteStageCard.swift
//  filmfreaks
//
//  Created by Marc Fechner on 08.06.26.
//

internal import SwiftUI

struct MovieRouletteStageCard: View {
    @MovieNightTheme private var theme
    @EnvironmentObject private var displaySettings: DisplaySettings
    @ObservedObject var viewModel: MovieRouletteViewModel
    let onSpin: (() -> Void)?

    init(viewModel: MovieRouletteViewModel, onSpin: (() -> Void)? = nil) {
        _viewModel = ObservedObject(wrappedValue: viewModel)
        self.onSpin = onSpin
    }

    private var m: DisplaySettings.LayoutMetrics { displaySettings.metrics }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Film auslosen")
                .font(.headline)

            Text(viewModel.isSpinning ? "Die Auslosung läuft. Der Gewinner wird anschließend angezeigt."
                : (viewModel.winningCandidate == nil ? "Starte eine Auslosung aus der gewählten Quelle." : viewModel.stageDescription))
                .font(.subheadline)
                .foregroundStyle(theme.metadata)
                .fixedSize(horizontal: false, vertical: true)

            if let message = viewModel.decisionReviewMessage {
                Label(message, systemImage: "arrow.clockwise.circle")
                    .font(.footnote)
                    .foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("movieNight.roulette.review")
            }

            MovieRouletteSpinStripView(
                displayCandidates: viewModel.displayCandidates,
                activeDisplayIndex: viewModel.activeDisplayIndex,
                isSpinning: viewModel.isSpinning,
                winningCandidateId: viewModel.winningCandidate?.id,
                sourceTitle: viewModel.selectedSource.title
            )
            .environmentObject(displaySettings)

            Button {
                if let onSpin { onSpin() }
                else { viewModel.spin() }
            } label: {
                Label(viewModel.spinButtonTitle, systemImage: viewModel.isSpinning ? "sparkles.rectangle.stack" : "play.circle.fill")
                    .font(.body.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .appearancePrimaryAction(displaySettings)
            .tint(theme.palette?.accent ?? displaySettings.tintColor)
            .disabled(viewModel.candidates.isEmpty || viewModel.isSpinning || viewModel.selectionFilter.enrichment.isRunning)
            .accessibilityIdentifier("movieNight.roulette.spin")
        }
        .padding(m.cardPadding + 2)
        .movieNightCardSurface()
    }
}

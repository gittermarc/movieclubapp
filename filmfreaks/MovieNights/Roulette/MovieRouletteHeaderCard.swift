//
//  MovieRouletteHeaderCard.swift
//  filmfreaks
//
//  Created by Marc Fechner on 08.06.26.
//

internal import SwiftUI

struct MovieRouletteHeaderCard: View {
    @MovieNightTheme private var theme
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.layoutDirection) private var direction
    @ScaledMetric(relativeTo: .body) private var sourceMinimumWidth: CGFloat = 240
    @ObservedObject var viewModel: MovieRouletteViewModel

    let onManagePresets: () -> Void

    private var m: DisplaySettings.LayoutMetrics { displaySettings.metrics }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            MovieNightAdaptiveRow(primaryMinimum: 180, spacing: m.rowHStackSpacing,
                forceVertical: textSize.isAccessibilitySize, direction: direction) {
                VStack(alignment: .leading, spacing: 6) {
                    Label {
                        Text("Filmroulette")
                            .font(.title3.weight(.semibold))
                            .fixedSize(horizontal: false, vertical: true)
                    } icon: {
                        Image(systemName: "sparkles.tv")
                            .symbolRenderingMode(theme.palette == nil ? .hierarchical : .monochrome)
                            .foregroundStyle(theme.palette?.accent ?? displaySettings.tintColor)
                    }

                    Text(viewModel.sourceDescription)
                        .font(.subheadline)
                        .foregroundStyle(theme.metadata)
                        .fixedSize(horizontal: false, vertical: true)
                }

                countBadge
            }

            sourcePicker

            if viewModel.selectedSource == .preset {
                presetSelectionCard
            }

            MovieNightWrappingLayout(spacing: m.chipContentSpacing, direction: direction) {
                sourceBadge(title: "Quelle", value: viewModel.sourceBadgeText)
                sourceBadge(title: "Status", value: viewModel.isSpinning ? "Dreht" : "Bereit")
            }
        }
        .padding(m.cardPadding + 2)
        .movieNightCardSurface()
    }

    @ViewBuilder
    private var sourcePicker: some View {
        if textSize.isAccessibilitySize { sourceControl.pickerStyle(.menu) }
        else {
            ViewThatFits(in: .horizontal) {
                sourceControl.pickerStyle(.segmented).frame(minWidth: sourceMinimumWidth)
                sourceControl.pickerStyle(.menu)
            }
        }
    }

    private var sourceControl: some View {
        Picker("Quelle", selection: Binding(get: { viewModel.selectedSource }, set: { viewModel.selectSource($0) })) {
            ForEach(MovieRouletteSource.allCases) { source in
                Text(source.title).tag(source)
            }
        }
        .accessibilityIdentifier("movieNight.roulette.source")
    }

    @ViewBuilder
    private var presetSelectionCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            MovieNightAdaptiveRow(primaryMinimum: 160, spacing: m.rowHStackSpacing,
                forceVertical: textSize.isAccessibilitySize, direction: direction) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Vordefinierte Auswahl")
                        .font(.headline)

                    if viewModel.selectedPresetSummary.isEmpty == false {
                        Text(viewModel.selectedPresetSummary)
                            .font(.footnote)
                            .foregroundStyle(theme.metadata)
                    }
                }

                Button {
                    onManagePresets()
                } label: {
                    Text(viewModel.availablePresets.isEmpty ? "Anlegen" : "Verwalten")
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(minHeight: 44)
                }
                .appearanceSecondaryAction(displaySettings)
                .disabled(!viewModel.canManagePresets)
            }

            if viewModel.availablePresets.isEmpty == false {
                Picker("Auswahl", selection: Binding(
                    get: { viewModel.selectedPresetId ?? viewModel.availablePresets.first?.id ?? UUID() },
                    set: { viewModel.selectPreset($0) }
                )) {
                    ForEach(viewModel.availablePresets) { preset in
                        Text(preset.displayName).tag(preset.id)
                    }
                }
                .pickerStyle(.menu)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius, style: .continuous)
                .fill(theme.palette?.inset ?? displaySettings.tintColor.opacity(0.08))
        )
    }

    private var countBadge: some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text(viewModel.candidateCountText)
                .font(.headline)
                .foregroundStyle(theme.palette?.accent ?? .primary)
            Text(viewModel.selectedSource == .preset ? "in Auswahl" : "im Backlog")
                .font(.caption)
                .foregroundStyle(theme.metadata)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius, style: .continuous)
                .fill(theme.palette?.softAccent ?? displaySettings.tintColor.opacity(0.12))
        )
    }

    private func sourceBadge(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(theme.metadata)
            Text(value)
                .font(.caption.weight(.semibold))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .movieNightInsetSurface()
    }

}

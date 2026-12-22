//
//  AppearanceSettingsView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 03.02.26.
//

internal import SwiftUI
internal import UIKit

struct AppearanceSettingsView: View {

    @EnvironmentObject private var displaySettings: DisplaySettings
    private var reader = AppearancePaletteReader()

    private var uiDensityHelpText: String {
        "\(displaySettings.uiDensity.shortHint) Ändert Abstände und Zeilenhöhe in Listen, Karten und Details."
    }

    private var cardStyleHelpText: String {
        "\(displaySettings.cardStyle.shortHint) Legt fest, ob Listen als Karten oder als schlichte Systemliste erscheinen."
    }

    private var posterGridDensityHelpText: String {
        "\(displaySettings.posterGridDensity.shortHint) Ändert die Postergröße im Cover-Grid."
    }

    var body: some View {
        let palette = reader.palette(for: displaySettings)
        List {

            if displaySettings.hasStorageError || displaySettings.launchProbe != nil {
                DisplayStorageSection()
            }

            // Presets
            Section {
                AppearancePresetPickerRow()
                    .listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))
                    .listRowBackground(Color.clear)
            } header: {
                Text("Presets")
            } footer: {
                Text("Du kannst jedes Preset anpassen. Seine Flächen bleiben dabei erhalten. Deinen Durchschnitt wählst du unabhängig davon unter „Listen & Inhalte“.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            // Preview
            Section {
                AppearancePreviewCard()
                    .listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))
                    .listRowBackground(Color.clear)
            } header: {
                Text("Vorschau")
            }

            // Theme
            Section("Farben") {
                Picker("Farbschema", selection: $displaySettings.colorScheme) {
                    ForEach(DisplaySettings.ColorSchemePreference.allCases) { option in
                        Text(option.label).tag(option)
                    }
                }
                .appearanceChoiceStyle()

                AccentColorGridPicker(selection: $displaySettings.accentColor)
            }

            // Typography
            Section("Typografie") {
                Picker("Schriftstil", selection: $displaySettings.fontDesign) {
                    ForEach(DisplaySettings.FontDesignPreference.allCases) { option in
                        Text(option.label).tag(option)
                    }
                }
                .appearanceChoiceStyle()

                FontDesignPreviewCard(design: displaySettings.preferredFontDesign)
            }

            // Layout
            Section("Layout") {
                Picker("UI-Dichte", selection: $displaySettings.uiDensity) {
                    ForEach(DisplaySettings.UIDensity.allCases) { density in
                        Text(density.label).tag(density)
                    }
                }
                .appearanceChoiceStyle()

                Text(uiDensityHelpText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)

                Picker("Card-Style", selection: $displaySettings.cardStyle) {
                    ForEach(DisplaySettings.CardStyle.allCases) { style in
                        Text(style.label).tag(style)
                    }
                }
                .appearanceChoiceStyle()

                Text(cardStyleHelpText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)

                CornerStylePickerRow()

                Picker("Grid-Dichte", selection: $displaySettings.posterGridDensity) {
                    ForEach(DisplaySettings.PosterGridDensity.allCases) { density in
                        Text(density.label).tag(density)
                    }
                }
                .appearanceChoiceStyle()

                Text(posterGridDensityHelpText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)
            }

            // List visibility
            Section("Listen & Inhalte") {
                Toggle("Bewertung anzeigen", isOn: $displaySettings.showRatings)

                if displaySettings.showRatings {
                    Picker("Durchschnitt", selection: $displaySettings.ratingDisplayMode) {
                        ForEach(RatingDisplayMode.allCases) { mode in
                            Text(mode.label).tag(mode)
                        }
                    }
                    .appearanceChoiceStyle()
                    .accessibilityIdentifier("appearance.ratingDisplayMode")

                    Text(displaySettings.ratingDisplayMode.helpText)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 2)

                    Picker("Rating-Badge", selection: $displaySettings.ratingBadgeStyle) {
                        ForEach(RatingBadgeStyle.allCases) { style in
                            Text(style.label).tag(style)
                        }
                    }

                    Text(displaySettings.ratingBadgeStyle.helpText)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 2)

                    Toggle("TMDb-Rating in Listen anzeigen", isOn: $displaySettings.showTMDbRatingsInLists)

                    Text("Wenn in der Gruppe noch keine Bewertung vorhanden ist, kann stattdessen das TMDb-Rating als Fallback angezeigt werden.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 2)
                }

                Toggle("Erscheinungsjahr anzeigen", isOn: $displaySettings.showMovieYearInLists)
                    .accessibilityIdentifier("appearance.showMovieYearInLists")
                Toggle("Gesehen-Datum anzeigen", isOn: $displaySettings.showWatchedDate)
                    .accessibilityIdentifier("appearance.showWatchedDate")
                Toggle("Ort anzeigen", isOn: $displaySettings.showWatchedLocation)
                Toggle("„Vorgeschlagen von“ anzeigen", isOn: $displaySettings.showSuggestedBy)

                Toggle("Poster in kompakter Liste", isOn: $displaySettings.showPosterInCompactList)
            }

            Section("Gruppenaktivität") {
                Toggle("Aktivitätszugang anzeigen", isOn: $displaySettings.showGroupActivityCard)
            }

            Section {
                Button(role: .destructive) {
                    displaySettings.resetToDefaults()
                } label: {
                    Label("Auf Standard zurücksetzen", systemImage: "arrow.counterclockwise")
                }
            } footer: {
                Text("Setzt die Darstellung einschließlich der individuellen Einstellungen auf die Standardwerte zurück.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .scrollContentBackground(palette.style == .standard ? .automatic : .hidden)
        .background(palette.canvasColor(standard: Color(.systemGroupedBackground)).ignoresSafeArea())
        .accessibilityIdentifier("appearance.list")
        .navigationTitle("Darstellung")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Typography Preview

private struct FontDesignPreviewCard: View {

    let design: Font.Design

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Vorschau")
                .font(.caption)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 6) {
                Text("Auf meiner Filmliste")
                    .font(.headline)

                Text("Dune • 2021 · 155 min")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Text("„Den möchte ich noch einmal im Kino sehen.“")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 6)
        }
        .fontDesign(design)
        .padding(.vertical, 4)
    }
}

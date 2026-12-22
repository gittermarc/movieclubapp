//
//  AppearanceSettingsView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 03.02.26.
//

internal import SwiftUI
internal import UIKit

struct AppearanceSettingsView: View {
    var body: some View {
        AppearanceSettingsList()
            .modifier(SettingsAppearanceBoundary())
    }
}

private struct AppearanceSettingsList: View {
    @MovieDetailTheme private var theme

    @EnvironmentObject private var displaySettings: DisplaySettings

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
                Text("Presets").foregroundStyle(theme.metadata)
            } footer: {
                Text("Du kannst jedes Preset anpassen. Seine Flächen bleiben dabei erhalten. Deinen Durchschnitt wählst du unabhängig davon unter „Listen & Inhalte“.")
                    .font(.footnote)
                    .foregroundStyle(theme.metadata)
            }

            // Preview
            Section {
                AppearancePreviewCard()
                    .listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))
                    .listRowBackground(Color.clear)
            } header: {
                Text("Vorschau").foregroundStyle(theme.metadata)
            }

            // Theme
            SettingsSection("Farben") {
                Picker("Farbschema", selection: $displaySettings.colorScheme) {
                    ForEach(DisplaySettings.ColorSchemePreference.allCases) { option in
                        Text(option.label).tag(option)
                    }
                }
                .appearanceChoiceStyle()
                .foregroundStyle(theme.text)

                AccentColorGridPicker(selection: $displaySettings.accentColor)
            }

            // Typography
            SettingsSection("Typografie") {
                Picker("Schriftstil", selection: $displaySettings.fontDesign) {
                    ForEach(DisplaySettings.FontDesignPreference.allCases) { option in
                        Text(option.label).tag(option)
                    }
                }
                .appearanceChoiceStyle()
                .foregroundStyle(theme.text)

                FontDesignPreviewCard(design: displaySettings.preferredFontDesign)
            }

            // Layout
            SettingsSection("Layout") {
                Picker("UI-Dichte", selection: $displaySettings.uiDensity) {
                    ForEach(DisplaySettings.UIDensity.allCases) { density in
                        Text(density.label).tag(density)
                    }
                }
                .appearanceChoiceStyle()
                .foregroundStyle(theme.text)

                Text(uiDensityHelpText)
                    .font(.footnote)
                    .foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)

                Picker("Card-Style", selection: $displaySettings.cardStyle) {
                    ForEach(DisplaySettings.CardStyle.allCases) { style in
                        Text(style.label).tag(style)
                    }
                }
                .appearanceChoiceStyle()
                .foregroundStyle(theme.text)

                Text(cardStyleHelpText)
                    .font(.footnote)
                    .foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)

                CornerStylePickerRow()

                Picker("Grid-Dichte", selection: $displaySettings.posterGridDensity) {
                    ForEach(DisplaySettings.PosterGridDensity.allCases) { density in
                        Text(density.label).tag(density)
                    }
                }
                .appearanceChoiceStyle()
                .foregroundStyle(theme.text)

                Text(posterGridDensityHelpText)
                    .font(.footnote)
                    .foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)
            }

            // List visibility
            SettingsSection("Listen & Inhalte") {
                Toggle("Bewertung anzeigen", isOn: $displaySettings.showRatings)
                    .foregroundStyle(theme.text)

                if displaySettings.showRatings {
                    Picker("Durchschnitt", selection: $displaySettings.ratingDisplayMode) {
                        ForEach(RatingDisplayMode.allCases) { mode in
                            Text(mode.label).tag(mode)
                        }
                    }
                    .appearanceChoiceStyle()
                    .foregroundStyle(theme.text)
                    .accessibilityIdentifier("appearance.ratingDisplayMode")

                    Text(displaySettings.ratingDisplayMode.helpText)
                        .font(.footnote)
                        .foregroundStyle(theme.metadata)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 2)

                    Picker("Rating-Badge", selection: $displaySettings.ratingBadgeStyle) {
                        ForEach(RatingBadgeStyle.allCases) { style in
                            Text(style.label).tag(style)
                        }
                    }
                    .foregroundStyle(theme.text)

                    Text(displaySettings.ratingBadgeStyle.helpText)
                        .font(.footnote)
                        .foregroundStyle(theme.metadata)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 2)

                    Toggle("TMDb-Rating in Listen anzeigen", isOn: $displaySettings.showTMDbRatingsInLists)
                        .foregroundStyle(theme.text)

                    Text("Wenn in der Gruppe noch keine Bewertung vorhanden ist, kann stattdessen das TMDb-Rating als Fallback angezeigt werden.")
                        .font(.footnote)
                        .foregroundStyle(theme.metadata)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 2)
                }

                Toggle("Erscheinungsjahr anzeigen", isOn: $displaySettings.showMovieYearInLists)
                    .foregroundStyle(theme.text)
                    .accessibilityIdentifier("appearance.showMovieYearInLists")
                Toggle("Gesehen-Datum anzeigen", isOn: $displaySettings.showWatchedDate)
                    .foregroundStyle(theme.text)
                    .accessibilityIdentifier("appearance.showWatchedDate")
                Toggle("Ort anzeigen", isOn: $displaySettings.showWatchedLocation)
                    .foregroundStyle(theme.text)
                Toggle("„Vorgeschlagen von“ anzeigen", isOn: $displaySettings.showSuggestedBy)
                    .foregroundStyle(theme.text)

                Toggle("Poster in kompakter Liste", isOn: $displaySettings.showPosterInCompactList)
                    .foregroundStyle(theme.text)
            }

            SettingsSection("Gruppenaktivität") {
                Toggle("Aktivitätszugang anzeigen", isOn: $displaySettings.showGroupActivityCard)
                    .foregroundStyle(theme.text)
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
                    .foregroundStyle(theme.metadata)
            }
            .settingsRow()
        }
        .settingsSurface()
        .accessibilityIdentifier("appearance.list")
        .navigationTitle("Darstellung")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Typography Preview

private struct FontDesignPreviewCard: View {
    @MovieDetailTheme private var theme

    let design: Font.Design

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Vorschau")
                .font(.caption)
                .foregroundStyle(theme.metadata)

            VStack(alignment: .leading, spacing: 6) {
                Text("Auf meiner Filmliste")
                    .foregroundStyle(theme.text)
                    .font(.headline)

                Text("Dune • 2021 · 155 min")
                    .font(.subheadline)
                    .foregroundStyle(theme.metadata)

                Text("„Den möchte ich noch einmal im Kino sehen.“")
                    .font(.footnote)
                    .foregroundStyle(theme.metadata)
            }
            .padding(.vertical, 6)
        }
        .fontDesign(design)
        .padding(.vertical, 4)
    }
}

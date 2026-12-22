//
//  DisplaySettings+Presets.swift
//  filmfreaks
//
//  Created by Marc Fechner on 04.02.26.
//

internal import SwiftUI

extension DisplaySettings {

    // MARK: - Presets

    /// Thematische Darstellung ohne Änderung des ausdrücklich gewählten Bewertungsmaßstabs.
    enum AppearancePreset: String, CaseIterable, Identifiable {
        case blockbuster
        case filmNoir
        case festivalCut
        case neonNight
        case redCarpet
        case driveIn

        var id: Self { self }

        var title: String {
            switch self {
            case .blockbuster: return "Blockbuster"
            case .filmNoir: return "Film Noir"
            case .festivalCut: return "Festival Cut"
            case .neonNight: return "Neon Night"
            case .redCarpet: return "Red Carpet"
            case .driveIn: return "Drive-In"
            }
        }

        var subtitle: String {
            switch self {
            case .blockbuster: return "Groß, warm, Kino-Feeling"
            case .filmNoir: return "Dunkel, minimal, kompromisslos"
            case .festivalCut: return "Hell, luftig, Arthouse-Vibe"
            case .neonNight: return "Modern, kontrastreich, Sci-Fi"
            case .redCarpet: return "Samtrot und Gold zur Premiere"
            case .driveIn: return "Sommerabend im Autokino"
            }
        }

        var systemImage: String {
            switch self {
            case .blockbuster: return "popcorn"
            case .filmNoir: return "moon.stars"
            case .festivalCut: return "ticket.fill"
            case .neonNight: return "sparkles"
            case .redCarpet: return "trophy.fill"
            case .driveIn: return "car.fill"
            }
        }

        /// Die vollständige Konfiguration, die dieses Preset setzt.
        var configuration: PresetConfiguration {
            switch self {
            case .blockbuster:
                return PresetConfiguration(
                    surfaceStyle: .standard,
                    colorScheme: .system,
                    accentColor: .orange,
                    fontDesign: .rounded,
                    uiDensity: .cozy,
                    cornerStyle: .extraRounded,
                    cardStyle: .cards,
                    posterGridDensity: .large,
                    showRatings: true,
                    showTMDbRatingsInLists: true,
                    ratingBadgeStyle: .pill,
                    showMovieYearInLists: true,
                    showWatchedDate: true,
                    showWatchedLocation: true,
                    showSuggestedBy: true,
                    showPosterInCompactList: true
                )

            case .filmNoir:
                return PresetConfiguration(
                    surfaceStyle: .standard,
                    colorScheme: .dark,
                    accentColor: .gray,
                    fontDesign: .serif,
                    uiDensity: .compact,
                    cornerStyle: .square,
                    cardStyle: .plain,
                    posterGridDensity: .normal,
                    showRatings: true,
                    showTMDbRatingsInLists: false,
                    ratingBadgeStyle: .pill,
                    showMovieYearInLists: true,
                    showWatchedDate: true,
                    showWatchedLocation: false,
                    showSuggestedBy: false,
                    showPosterInCompactList: false
                )

            case .festivalCut:
                return PresetConfiguration(
                    surfaceStyle: .standard,
                    colorScheme: .light,
                    accentColor: .teal,
                    fontDesign: .serif,
                    uiDensity: .cozy,
                    cornerStyle: .rounded,
                    cardStyle: .cards,
                    posterGridDensity: .normal,
                    showRatings: true,
                    showTMDbRatingsInLists: true,
                    ratingBadgeStyle: .pill,
                    showMovieYearInLists: true,
                    showWatchedDate: true,
                    showWatchedLocation: true,
                    showSuggestedBy: true,
                    showPosterInCompactList: true
                )

            case .neonNight:
                return PresetConfiguration(
                    surfaceStyle: .standard,
                    colorScheme: .dark,
                    accentColor: .cyan,
                    fontDesign: .system,
                    uiDensity: .normal,
                    cornerStyle: .rounded,
                    cardStyle: .cards,
                    posterGridDensity: .small,
                    showRatings: true,
                    showTMDbRatingsInLists: true,
                    ratingBadgeStyle: .pill,
                    showMovieYearInLists: true,
                    showWatchedDate: true,
                    showWatchedLocation: true,
                    showSuggestedBy: true,
                    showPosterInCompactList: true
                )

            case .redCarpet:
                return PresetConfiguration(
                    surfaceStyle: .redCarpet,
                    colorScheme: .dark,
                    accentColor: .champagne,
                    fontDesign: .serif,
                    uiDensity: .cozy,
                    cornerStyle: .rounded,
                    cardStyle: .cards,
                    posterGridDensity: .large,
                    showRatings: true,
                    showTMDbRatingsInLists: true,
                    ratingBadgeStyle: .starAndNumber,
                    showMovieYearInLists: true,
                    showWatchedDate: true,
                    showWatchedLocation: false,
                    showSuggestedBy: false,
                    showPosterInCompactList: true
                )

            case .driveIn:
                return PresetConfiguration(
                    surfaceStyle: .driveIn,
                    colorScheme: .light,
                    accentColor: .cobalt,
                    fontDesign: .rounded,
                    uiDensity: .normal,
                    cornerStyle: .extraRounded,
                    cardStyle: .plain,
                    posterGridDensity: .normal,
                    showRatings: true,
                    showTMDbRatingsInLists: true,
                    ratingBadgeStyle: .averagePrefix,
                    showMovieYearInLists: true,
                    showWatchedDate: true,
                    showWatchedLocation: false,
                    showSuggestedBy: false,
                    showPosterInCompactList: true
                )
            }
        }
    }

    /// Nur die von einem Preset angewandten Darstellungswerte.
    /// Der Bewertungsmaßstab ist eine unabhängige Auswahl und gehört nicht zur Erkennung.
    struct PresetConfiguration: Equatable {
        let surfaceStyle: AppearanceSurfaceStyle
        let colorScheme: ColorSchemePreference
        let accentColor: AccentColorPreference
        let fontDesign: FontDesignPreference
        let uiDensity: UIDensity

        let cornerStyle: CornerStyle

        let cardStyle: CardStyle
        let posterGridDensity: PosterGridDensity

        let showRatings: Bool
        let showTMDbRatingsInLists: Bool
        let ratingBadgeStyle: RatingBadgeStyle
        let showMovieYearInLists: Bool
        let showWatchedDate: Bool
        let showWatchedLocation: Bool
        let showSuggestedBy: Bool
        let showPosterInCompactList: Bool
    }

    /// Welches Preset passt exakt zu den aktuellen Einstellungen? (Wenn keins passt: `nil` = individuell)
    var currentPreset: AppearancePreset? {
        let current = currentPresetConfiguration
        return AppearancePreset.allCases.first(where: { $0.configuration == current })
    }

    func applyPreset(_ preset: AppearancePreset) {
        beginDisplayBatch()
        defer { finishDisplayBatch() }
        let c = preset.configuration

        surfaceStyle = c.surfaceStyle
        colorScheme = c.colorScheme
        accentColor = c.accentColor
        fontDesign = c.fontDesign
        uiDensity = c.uiDensity

        cornerStyle = c.cornerStyle

        cardStyle = c.cardStyle
        posterGridDensity = c.posterGridDensity

        showRatings = c.showRatings
        showTMDbRatingsInLists = c.showTMDbRatingsInLists
        ratingBadgeStyle = c.ratingBadgeStyle
        showMovieYearInLists = c.showMovieYearInLists
        showWatchedDate = c.showWatchedDate
        showWatchedLocation = c.showWatchedLocation
        showSuggestedBy = c.showSuggestedBy
        showPosterInCompactList = c.showPosterInCompactList
    }

    private var currentPresetConfiguration: PresetConfiguration {
        PresetConfiguration(
            surfaceStyle: surfaceStyle,
            colorScheme: colorScheme,
            accentColor: accentColor,
            fontDesign: fontDesign,
            uiDensity: uiDensity,
            cornerStyle: cornerStyle,
            cardStyle: cardStyle,
            posterGridDensity: posterGridDensity,
            showRatings: showRatings,
            showTMDbRatingsInLists: showTMDbRatingsInLists,
            ratingBadgeStyle: ratingBadgeStyle,
            showMovieYearInLists: showMovieYearInLists,
            showWatchedDate: showWatchedDate,
            showWatchedLocation: showWatchedLocation,
            showSuggestedBy: showSuggestedBy,
            showPosterInCompactList: showPosterInCompactList
        )
    }
}

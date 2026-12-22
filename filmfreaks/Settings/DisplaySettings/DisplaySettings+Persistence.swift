//
//  DisplaySettings+Persistence.swift
//  filmfreaks
//
//  Created by Marc Fechner on 03.02.26.
//

import Foundation

extension DisplaySettings {

    // MARK: - Load

    /// Liest explizite Dateiwahl vor bestehenden Defaults und überschreibt die
    /// bereits gesetzten Default-Werte. (Keine Side-Effects, keine Writes.)
    func loadFromDefaults() {
        guard !isLoadingDefaults, defaults != nil else { return }
        isLoadingDefaults = true
        defer { isLoadingDefaults = false }

        self.surfaceStyle = readSurfaceStyle()

        let schemeRaw = readText(forKey: Keys.colorScheme) ?? Self.defaultColorScheme.rawValue
        self.colorScheme = ColorSchemePreference(rawValue: schemeRaw) ?? Self.defaultColorScheme

        let accentRaw = readText(forKey: Keys.accentColor) ?? Self.defaultAccentColor.rawValue
        self.accentColor = AccentColorPreference(rawValue: accentRaw) ?? Self.defaultAccentColor

        let fontRaw = readText(forKey: Keys.fontDesign) ?? Self.defaultFontDesign.rawValue
        self.fontDesign = FontDesignPreference(rawValue: fontRaw) ?? Self.defaultFontDesign

        let densityRaw = readText(forKey: Keys.uiDensity) ?? Self.defaultUIDensity.rawValue
        self.uiDensity = UIDensity(rawValue: densityRaw) ?? Self.defaultUIDensity

        let cornerRaw = readText(forKey: Keys.cornerStyle) ?? Self.defaultCornerStyle.rawValue
        self.cornerStyle = CornerStyle(rawValue: cornerRaw) ?? Self.defaultCornerStyle

        let cardRaw = readText(forKey: Keys.cardStyle) ?? Self.defaultCardStyle.rawValue
        self.cardStyle = CardStyle(rawValue: cardRaw) ?? Self.defaultCardStyle

        let gridRaw = readText(forKey: Keys.posterGridDensity) ?? Self.defaultPosterGridDensity.rawValue
        self.posterGridDensity = PosterGridDensity(rawValue: gridRaw) ?? Self.defaultPosterGridDensity

        self.showRatings = readBool(forKey: Keys.showRatings, defaultValue: Self.defaultShowRatings)
        self.showTMDbRatingsInLists = readBool(forKey: Keys.showTMDbRatingsInLists, defaultValue: Self.defaultShowTMDbRatingsInLists)

        let modeRaw = readText(forKey: Keys.ratingDisplayMode) ?? Self.defaultRatingDisplayMode.rawValue
        self.ratingDisplayMode = RatingDisplayMode(rawValue: modeRaw) ?? Self.defaultRatingDisplayMode

        let badgeRaw = readText(forKey: Keys.ratingBadgeStyle) ?? Self.defaultRatingBadgeStyle.rawValue
        self.ratingBadgeStyle = RatingBadgeStyle(rawValue: badgeRaw) ?? Self.defaultRatingBadgeStyle

        self.showMovieYearInLists = readBool(forKey: Keys.showMovieYearInLists, defaultValue: Self.defaultShowMovieYearInLists)

        self.showWatchedDate = readBool(forKey: Keys.showWatchedDate, defaultValue: Self.defaultShowWatchedDate)
        self.showWatchedLocation = readBool(forKey: Keys.showWatchedLocation, defaultValue: Self.defaultShowWatchedLocation)
        self.showSuggestedBy = readBool(forKey: Keys.showSuggestedBy, defaultValue: Self.defaultShowSuggestedBy)
        self.showPosterInCompactList = readBool(forKey: Keys.showPosterInCompactList, defaultValue: Self.defaultShowPosterInCompactList)

        self.showGroupActivityCard = readBool(forKey: Keys.showGroupActivityCard, defaultValue: Self.defaultShowGroupActivityCard)
    }

    // MARK: - Helpers

    /// An unknown or mistyped archive value still outranks a stale defaults mirror.
    private func readSurfaceStyle() -> AppearanceSurfaceStyle {
        let raw: String?
        switch archive?.value(for: Keys.surfaceStyle) {
        case .text(let value)?: raw = value
        case .flag(_)?: return Self.defaultSurfaceStyle
        case nil: raw = defaults?.string(forKey: Keys.surfaceStyle)
        }
        return raw.flatMap { AppearanceSurfaceStyle(rawValue: $0) } ?? Self.defaultSurfaceStyle
    }

    private func readText(forKey key: String) -> String? {
        if case .text(let text)? = archive?.value(for: key) { return text }
        return defaults?.string(forKey: key)
    }

    private func readBool(forKey key: String, defaultValue: Bool) -> Bool {
        if case .flag(let flag)? = archive?.value(for: key) { return flag }
        return defaults?.object(forKey: key) as? Bool ?? defaultValue
    }
}

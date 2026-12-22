//
//  DisplaySettings.swift
//  filmfreaks
//
//  Created by Marc Fechner on 03.02.26.
//

internal import SwiftUI
import Combine
import Foundation

/// Zentrale Darstellungseinstellungen mit optionaler lokaler Datei.
///
/// Hinweis: Die Datei enthält bewusst nur "Kern + Stored Properties".
/// Alles Weitere ist in `DisplaySettings+*.swift` Extensions gesplittet.
final class DisplaySettings: ObservableObject {

    // MARK: - Storage Keys

    /// Access-Level ist absichtlich nicht `private`, damit Split-Extensions in
    /// separaten Dateien darauf zugreifen können. Bitte nicht extern nutzen.
    enum Keys {
        static let surfaceStyle = "DisplaySettings_SurfaceStyle"
        static let colorScheme = "DisplaySettings_ColorScheme"
        static let accentColor = "DisplaySettings_AccentColor"

        static let fontDesign = "DisplaySettings_FontDesign"

        static let uiDensity = "DisplaySettings_UIDensity"

        static let cornerStyle = "DisplaySettings_CornerStyle"

        static let cardStyle = "DisplaySettings_CardStyle"
        static let posterGridDensity = "DisplaySettings_PosterGridDensity"

        static let showRatings = "DisplaySettings_ShowRatings"
        static let showTMDbRatingsInLists = "DisplaySettings_ShowTMDbRatingsInLists"
        static let ratingDisplayMode = "DisplaySettings_RatingDisplayMode"
        static let ratingBadgeStyle = "DisplaySettings_RatingBadgeStyle"
        static let showMovieYearInLists = "DisplaySettings_ShowMovieYearInLists"
        static let showWatchedDate = "DisplaySettings_ShowWatchedDate"
        static let showWatchedLocation = "DisplaySettings_ShowWatchedLocation"
        static let showSuggestedBy = "DisplaySettings_ShowSuggestedBy"

        static let showPosterInCompactList = "DisplaySettings_ShowPosterInCompactList"

        static let showGroupActivityCard = "DisplaySettings_ShowGroupActivityCard"
    }

    /// Access-Level ist absichtlich nicht `private`, damit Split-Extensions in
    /// separaten Dateien darauf zugreifen können.
    let defaults: UserDefaults?

    // loadFromDefaults() runs after initialization, so its assignments fire didSet.
    var isLoadingDefaults = false
    let archive: DisplaySettingsArchive?
    let launchProbe: DefaultsLaunchProbe.Status?
    @Published private(set) var hasStorageError = false
    private var batchDepth = 0

    func beginDisplayBatch() { batchDepth += 1 }

    func finishDisplayBatch() {
        batchDepth -= 1
        if batchDepth == 0 { retrySavingIfNeeded() }
    }

    private func persist(_ value: DisplaySettingsArchive.Value, forKey key: String) {
        guard !isLoadingDefaults, let defaults else { return }
        guard let archive else {
            value.mirror(to: defaults, key: key)
            return
        }
        archive.stage(value, for: key)
        if batchDepth == 0 { retrySavingIfNeeded() }
    }

    func retrySavingIfNeeded() {
        guard let archive, let defaults, batchDepth == 0 else { return }
        let wasUnavailable = archive.failed
        archive.commit(mirroringTo: defaults)
        if hasStorageError != archive.failed { hasStorageError = archive.failed }
        if wasUnavailable && !archive.failed { loadFromDefaults() }
    }

    // MARK: - Persisted Properties

    /// Independent of preset recognition, the requested scheme and the manual accent.
    @Published var surfaceStyle: AppearanceSurfaceStyle {
        didSet { persist(.text(surfaceStyle.rawValue), forKey: Keys.surfaceStyle) }
    }

    @Published var colorScheme: ColorSchemePreference {
        didSet { persist(.text(colorScheme.rawValue), forKey: Keys.colorScheme) }
    }

    @Published var accentColor: AccentColorPreference {
        didSet { persist(.text(accentColor.rawValue), forKey: Keys.accentColor) }
    }

    @Published var fontDesign: FontDesignPreference {
        didSet { persist(.text(fontDesign.rawValue), forKey: Keys.fontDesign) }
    }

    @Published var uiDensity: UIDensity {
        didSet { persist(.text(uiDensity.rawValue), forKey: Keys.uiDensity) }
    }

    /// Rundungs-Stil (Square / Rounded / Extra).
    @Published var cornerStyle: CornerStyle {
        didSet { persist(.text(cornerStyle.rawValue), forKey: Keys.cornerStyle) }
    }

    /// Card-Style für Listen (Karten vs. Plain).
    @Published var cardStyle: CardStyle {
        didSet { persist(.text(cardStyle.rawValue), forKey: Keys.cardStyle) }
    }

    /// Dichte für die Poster-Grid Ansicht.
    @Published var posterGridDensity: PosterGridDensity {
        didSet { persist(.text(posterGridDensity.rawValue), forKey: Keys.posterGridDensity) }
    }

    // Liste: Sichtbarkeit
    @Published var showRatings: Bool {
        didSet { persist(.flag(showRatings), forKey: Keys.showRatings) }
    }

    /// Wenn aktiv, dürfen TMDb-Ratings als Fallback in Listen angezeigt werden
    /// (z.B. wenn die Gruppe noch keine Bewertung vergeben hat).
    @Published var showTMDbRatingsInLists: Bool {
        didSet { persist(.flag(showTMDbRatingsInLists), forKey: Keys.showTMDbRatingsInLists) }
    }

    /// Welche Kennzahl wird als "Ø" angezeigt? (Bewertung vs Fazit)
    @Published var ratingDisplayMode: RatingDisplayMode {
        didSet { persist(.text(ratingDisplayMode.rawValue), forKey: Keys.ratingDisplayMode) }
    }

    /// Wie wird die Bewertungs-Kennzahl in Listen gerendert? (Pill / Compact / Star+Zahl / Ø)
    @Published var ratingBadgeStyle: RatingBadgeStyle {
        didSet { persist(.text(ratingBadgeStyle.rawValue), forKey: Keys.ratingBadgeStyle) }
    }

    /// Wenn deaktiviert, wird in Listen das Erscheinungsjahr nicht angezeigt.
    @Published var showMovieYearInLists: Bool {
        didSet { persist(.flag(showMovieYearInLists), forKey: Keys.showMovieYearInLists) }
    }

    @Published var showWatchedDate: Bool {
        didSet { persist(.flag(showWatchedDate), forKey: Keys.showWatchedDate) }
    }

    @Published var showWatchedLocation: Bool {
        didSet { persist(.flag(showWatchedLocation), forKey: Keys.showWatchedLocation) }
    }

    @Published var showSuggestedBy: Bool {
        didSet { persist(.flag(showSuggestedBy), forKey: Keys.showSuggestedBy) }
    }

    @Published var showPosterInCompactList: Bool {
        didSet { persist(.flag(showPosterInCompactList), forKey: Keys.showPosterInCompactList) }
    }

    /// Wenn deaktiviert, wird der Aktivitätszugang in der Context-Bar ausgeblendet.
    @Published var showGroupActivityCard: Bool {
        didSet { persist(.flag(showGroupActivityCard), forKey: Keys.showGroupActivityCard) }
    }

    // MARK: - Init

    convenience init(defaults: UserDefaults = DataSafetyRuntime.defaults,
                     archive: DisplaySettingsArchive? = nil, launchProbe: DefaultsLaunchProbe.Status? = nil) {
        self.init(backing: defaults, archive: archive, launchProbe: launchProbe)
    }

    /// Layout hosts get independent, editable factory values without opening a domain.
    static func transient() -> DisplaySettings {
        DisplaySettings(backing: nil, archive: nil, launchProbe: nil)
    }

    private init(backing: UserDefaults?, archive: DisplaySettingsArchive?,
                 launchProbe: DefaultsLaunchProbe.Status?) {
        self.defaults = backing
        self.archive = archive
        self.launchProbe = launchProbe

        // Erst die Startwerte setzen. Beim anschließenden Einlesen sind
        // die Schreibzugriffe der Property-Observer gesperrt.
        self.surfaceStyle = Self.defaultSurfaceStyle
        self.colorScheme = Self.defaultColorScheme
        self.accentColor = Self.defaultAccentColor
        self.fontDesign = Self.defaultFontDesign
        self.uiDensity = Self.defaultUIDensity
        self.cornerStyle = Self.defaultCornerStyle
        self.cardStyle = Self.defaultCardStyle
        self.posterGridDensity = Self.defaultPosterGridDensity
        self.showRatings = Self.defaultShowRatings
        self.showTMDbRatingsInLists = Self.defaultShowTMDbRatingsInLists
        self.ratingDisplayMode = Self.defaultRatingDisplayMode
        self.ratingBadgeStyle = Self.defaultRatingBadgeStyle
        self.showMovieYearInLists = Self.defaultShowMovieYearInLists
        self.showWatchedDate = Self.defaultShowWatchedDate
        self.showWatchedLocation = Self.defaultShowWatchedLocation
        self.showSuggestedBy = Self.defaultShowSuggestedBy
        self.showPosterInCompactList = Self.defaultShowPosterInCompactList
        self.showGroupActivityCard = Self.defaultShowGroupActivityCard

        hasStorageError = archive?.failed ?? false
        loadFromDefaults()
    }
}

#if DEBUG
internal import SwiftUI

/// Writes only our existing override key; system accessibility values stay read-only.
struct AppShellUITestClubPresentation: ViewModifier {
    @ObservedObject var fixture: AppShellUITestFixture
    @Environment(\.dynamicTypeSize) private var systemTextSize

    func body(content: Content) -> some View {
        content
            .dynamicTypeSize(textSize)
            .environment(\.movieDetailAccessibilityOverride, override)
    }

    private var textSize: DynamicTypeSize {
        if let library = AppShellUITestLibraryData.requested {
            return library == .accessible ? .accessibility3 : .large
        }
        if AppShellUITestConfiguration.testsAccessibleDisplay { return .accessibility5 }
        #if targetEnvironment(simulator)
        if AppShellUITestYearClubData.accessible { return .accessibility5 }
        #endif
        if AppShellUITestConfiguration.exportLargeText { return .accessibility5 }
        if AppShellUITestConfiguration.usesRecommendations {
            return AppShellUITestConfiguration.narrowRecommendations ? .accessibility5 : .large
        }
        if fixture.performance != nil { return .large }
        if AppShellUITestConfiguration.usesAccessibleGroups { return .accessibility5 }
        if AppShellUITestConfiguration.usesMonthActions { return .large }
        if AppShellUITestPlanningData.isEnabled { return fixture.planningUsesLargeText ? .accessibility5 : .large }
        guard AppShellUITestConfiguration.probesClubLayout else { return systemTextSize }
        return fixture.clubUsesLargeText ? .accessibility3 : .large
    }

    private var override: MovieDetailAccessibilitySettings? {
        #if targetEnvironment(simulator)
        if AppShellUITestYearClubData.accessible {
            return MovieDetailAccessibilitySettings(reduceMotion: true, reduceTransparency: true,
                increasedContrast: true)
        }
        #endif
        if AppShellUITestLibraryData.requested == .accessible || AppShellUITestConfiguration.testsAccessibleDisplay
            || AppShellUITestConfiguration.usesAccessibleGroups
            || AppShellUITestConfiguration.usesMonthActions
            || AppShellUITestConfiguration.narrowRecommendations {
            return MovieDetailAccessibilitySettings(reduceMotion: true, reduceTransparency: true,
                increasedContrast: true)
        }
        if AppShellUITestPlanningData.isEnabled {
            return MovieDetailAccessibilitySettings(reduceMotion: fixture.planningReducesMotion,
                reduceTransparency: fixture.planningReducesTransparency,
                increasedContrast: fixture.planningIncreasesContrast)
        }
        guard AppShellUITestConfiguration.probesClubLayout else { return nil }
        return MovieDetailAccessibilitySettings(reduceMotion: AppShellUITestConfiguration.clubReducesMotion,
            reduceTransparency: AppShellUITestConfiguration.clubReducesTransparency,
            increasedContrast: AppShellUITestConfiguration.clubIncreasesContrast)
    }
}

extension AppShellUITestFixture {
    func prepareClubPresentation() {
        if let preset = AppShellUITestConfiguration.clubCinemaPreset {
            displaySettings.applyPreset(preset)
            return
        }
        switch AppShellUITestConfiguration.clubDisplayStyle {
        case "compact-plain":
            displaySettings.uiDensity = .compact
            displaySettings.cardStyle = .plain
            displaySettings.cornerStyle = .square
            displaySettings.fontDesign = .serif
            displaySettings.accentColor = .orange
            displaySettings.colorScheme = .light
        case "cozy-dark":
            displaySettings.uiDensity = .cozy
            displaySettings.cardStyle = .cards
            displaySettings.cornerStyle = .extraRounded
            displaySettings.fontDesign = .rounded
            displaySettings.accentColor = .mint
            displaySettings.colorScheme = .dark
        default: break
        }
    }

    func toggleClubRefreshPresentation() {
        movieNightStore.isLoaded.toggle()
    }
}
#endif

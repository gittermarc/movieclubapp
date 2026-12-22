#if DEBUG && targetEnvironment(simulator)
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
struct ContentLibraryControlsHostingTests {
    private typealias Preset = DisplaySettings.AppearancePreset

    @Test func modeLabelsSearchAndMenuInksRespectEffectiveSchemeAndManualTint() {
        let display = DisplaySettings.transient()
        for preset in [Preset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            for scheme in [ColorScheme.light, .dark] {
                for high in [false, true] {
                    let ctx = AppearanceTestContext(scheme, high: high, opaque: high)
                    for accent in [preset.configuration.accentColor, .yellow, .blue] {
                        display.accentColor = accent
                        let surface = ctx.resolve(display.surfaceStyle, display, accent: .currentSetting)
                        let ink = ContentLibraryModeColors(palette: surface)
                        for pair in [ink.active, ink.rest] {
                            #expect(ctx.sample(pair.foreground).ratio(over: ctx.sample(pair.fill)) >= 4.5)
                        }
                        #expect(ctx.sample(ink.active.fill).ratio(over: ctx.sample(ink.rest.fill)) >= 3)
                        for background in [surface.canvas, surface.softAccent, surface.card] {
                            let fill = ctx.sample(background)
                            #expect(ctx.sample(surface.metadata).ratio(over: fill) >= 4.5)
                            #expect(ctx.sample(surface.accent).ratio(over: fill) >= 4.5)
                            #expect(ctx.sample(surface.controlOutline).ratio(over: fill) >= 3)
                        }
                    }
                }
            }
        }
    }

    @Test func applyingColorsToOneNativePickerKeepsTheBoundList() throws {
        let display = DisplaySettings.transient()
        let picker = UISegmentedControl(items: MovieListMode.allCases.map(\.rawValue))
        let state = LibraryChoiceProbe()
        for preset in [Preset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            let ctx = AppearanceTestContext(display.preferredColorScheme ?? .light)
            let palette = ctx.resolve(display.surfaceStyle, display, accent: .currentSetting)
            let colors = ContentLibraryModeColors(palette: palette)
            let control = ContentLibrarySegments(selection: state.binding, colors: colors,
                                                 font: .systemFont(ofSize: 15))
            let previous = state.value
            control.configure(picker)
            #expect(state.value == previous)
            #expect(picker.titleForSegment(at: picker.selectedSegmentIndex) == previous.rawValue)
            let fill = try #require(picker.selectedSegmentTintColor)
            let attributes = picker.titleTextAttributes(for: .selected)
            let ink = try #require(attributes?[.foregroundColor] as? UIColor)
            #expect(ctx.sample(Color(uiColor: fill)).bytes == ctx.sample(colors.active.fill).bytes)
            #expect(ctx.sample(Color(uiColor: ink)).bytes == ctx.sample(colors.active.foreground).bytes)
            let coordinator = control.makeCoordinator()
            picker.selectedSegmentIndex = previous == .watched ? 1 : 0
            coordinator.changed(picker)
            #expect(state.value == (previous == .watched ? .backlog : .watched))
        }
    }

    @Test func narrowHeaderRetainsQueriesCountsAndOfflineDetailsAtAccessibilitySize() throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        let display = DisplaySettings.transient()
        for preset in [Preset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            for mode in MovieListMode.allCases {
                let normal = measure(display, mode, .large)
                let large = measure(display, mode, .accessibility3)
                for size in [normal, large] {
                    #expect(size.height.isFinite && size.height > 44 && size.height < 10_000)
                    #expect(size.width.isFinite && size.width > 0 && size.width <= 321)
                }
                #expect(large.height > normal.height)
                #expect(display.currentPreset == preset)
            }
        }
    }

    private func measure(_ display: DisplaySettings, _ mode: MovieListMode, _ size: DynamicTypeSize) -> CGSize {
        let context = AppearanceTestContext(display.preferredColorScheme ?? .light, high: true, opaque: true)
        let palette = context.resolve(display.surfaceStyle, display, accent: .currentSetting)
        let view = LibraryControlsProbe(metrics: display.metrics, palette: palette, mode: mode)
            .movieClubAppearance(display)
            .dynamicTypeSize(size)
            .environment(\.colorScheme, context.environment.colorScheme)
            .environment(\.movieDetailAccessibilityOverride, context.access)
        return UIHostingController(rootView: view).sizeThatFits(in: CGSize(width: 320, height: 10_000))
    }
}

@MainActor
private final class LibraryChoiceProbe {
    var value = MovieListMode.watched
    var binding: Binding<MovieListMode> {
        Binding(get: { self.value }, set: { self.value = $0 })
    }
}

private struct LibraryControlsProbe: View {
    let metrics: DisplaySettings.LayoutMetrics
    let palette: AppearancePalette
    let mode: MovieListMode
    @FocusState private var focused: Bool
    @State private var query = "Ein Film mit einem längeren Titel aus der Sammlung"

    var body: some View {
        VStack {
            ContentHeaderView(
                activeListTotalCount: 1234, selectedMode: .constant(mode),
                onModeChanged: { Issue.record("Unexpected mode change") }, metrics: metrics,
                selectedSort: .constant(.titleAZ), filterByUser: .constant(nil), users: [],
                filterLabelText: "Alle", filterHintText: nil,
                viewStyleRaw: .constant(MovieViewStyle.compactList.rawValue), selectedViewStyle: .compactList,
                isConnected: false, isSyncing: false, pendingChangesCount: 3,
                lastError: "Die Verbindung zum Server wurde unterbrochen.",
                personalRatingFilter: .constant(.missingOwnRating), activeSearchText: $query,
                activeListResultCount: 12, clubOrder: .constant(mode == .backlog), surfacePalette: palette
            )
            InListSearchBar(placeholder: "Filme durchsuchen", text: $query,
                            isFocused: $focused, metrics: metrics, surfacePalette: palette)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}
#endif

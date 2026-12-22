#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

/// One local collection and one preference owner, as in two live windows.
/// Each page observes its own shell. The probe lives inside the actual target.
@MainActor
struct ThemeWindowPages {
    let stores: CollectionExportTestStores
    let display = DisplaySettings.transient()
    let editorShell = AppShellState()
    let exportShell = AppShellState()
    let editorProbe = AppearanceHostProbe()
    let exportProbe = AppearanceHostProbe()
    let exportFrames = CollectionExportHostingFrames()
    let disk = RatingDraftTestFileAccess()
    let writes = TestEventCounter()

    func editorWindow(for movie: Movie, session: MovieRatingFlowSession) throws -> SettledHostingWindow {
        let avatarFile = stores.resources.rootURL.appendingPathComponent("avatar")
        let avatars = MemberAvatarImageClient(fileURL: { _, _ in avatarFile },
            cache: MemberAvatarImageCache(read: { _ in throw URLError(.cancelled) }))
        let page = RatingTarget(shell: editorShell, movie: movie, session: session, probe: editorProbe,
                                defaults: stores.resources.defaults)
            .environmentObject(stores.movies)
            .environmentObject(stores.users)
            .environment(\.memberAvatarImageClient, avatars)
            .environment(\.cachedImageClient, CachedImageClient(load: { _, _ in throw URLError(.cancelled) }))
            .movieClubAppearance(display)
            .environment(\.colorScheme, .dark)
        return try SettledHostingWindow(rootView: page, viewport: CGSize(width: 320, height: 720))
    }

    func exportWindow() throws -> SettledHostingWindow {
        let now = try CollectionExportProjectionFixture.time()
        let writer = CollectionExportWriter { [writes] document, format, limit in
            writes.increment()
            return try await CollectionExportWriter.standard.encode(document, format, limit)
        }
        let service = SettingsCacheService(read: { .complete(bytes: 0) }, clear: {})
        let page = ExportTarget(shell: exportShell, probe: exportProbe,
                                cache: SettingsCacheViewModel(service: service),
                                dependencies: CollectionExportDependencies(time: { now }, writer: writer))
            .environmentObject(stores.movies)
            .environmentObject(stores.users)
            .environmentObject(stores.groups)
            .environmentObject(NetworkMonitor(isolatedConnection: false))
            .environment(\.collectionExportGeometry, { [exportFrames] key, frame in
                exportFrames.latest[key] = frame
            })
            .movieClubAppearance(display)
            .environment(\.colorScheme, .light)
        return try SettledHostingWindow(rootView: page, viewport: CGSize(width: 1024, height: 768))
    }
}

private struct RatingTarget: View {
    @ObservedObject var shell: AppShellState
    let movie: Movie
    let session: MovieRatingFlowSession
    let probe: AppearanceHostProbe
    let defaults: UserDefaults

    var body: some View {
        if shell.presentation == .rating(session.request), shell.movieSelection?.movieID == movie.id {
            MovieRatingsSheetView(movie: .constant(movie), draftEditor: session.editor,
                onClose: {
                    Issue.record("Unerwartetes Schließen der Bewertung")
                    return false
                },
                onEdit: { Issue.record("Unerwartete Eingabe") },
                eligibleMembers: YearInReviewHistory.members,
                uiDefaults: defaults,
                onSave: { Issue.record("Unerwartete Abgabe der Bewertung") })
                .background { AppearanceHostedPage(sink: probe).hidden() }
        }
    }
}

private struct ExportTarget: View {
    @ObservedObject var shell: AppShellState
    let probe: AppearanceHostProbe
    let cache: SettingsCacheViewModel
    let dependencies: CollectionExportDependencies

    var body: some View {
        let host = SettingsHost.window(shell, dependencies)
        NavigationStack(path: $shell.settingsPath) {
            SettingsView(host: host, cacheState: cache)
                .navigationDestination(for: SettingsDestination.self) { destination in
                    SettingsDestinationView(destination: destination, host: host)
                        .background { AppearanceHostedPage(sink: probe).hidden() }
                }
        }
    }
}
#endif

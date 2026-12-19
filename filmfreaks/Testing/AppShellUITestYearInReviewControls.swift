#if DEBUG
import Foundation
internal import SwiftUI

/// The controls can change only the isolated session's stores. They never open
/// a review or render an expected result on behalf of the production view.
@MainActor
struct AppShellUITestYearInReviewControls: View {
    private typealias History = AppShellUITestYearInReview

    @ObservedObject var fixture: AppShellUITestFixture
    @ObservedObject var shell: AppShellState
    @State private var cacheBackup: Data?
    @State private var failure: String?

    var body: some View {
        VStack(spacing: 2) {
            HStack {
                if let error = failure ?? fixture.preparationError {
                    Text(error).accessibilityIdentifier("shell.fixture.error")
                } else {
                    Text("Isoliert").accessibilityIdentifier("shell.fixture.ready")
                }
                Text(shell.selectedTab.rawValue).accessibilityIdentifier("shell.fixture.selectedTab")
                Text(String(shell.statsPath.count)).accessibilityIdentifier("shell.fixture.statsPathCount")
                Text(fixture.forcedWidth == nil ? "window" : "320").accessibilityIdentifier("shell.fixture.width")
                Text(fixture.fixtureNetworkAvailable ? "online" : "offline")
                    .accessibilityIdentifier("shell.fixture.network")
            }
            if let progress = fixture.statsProgress {
                AppShellUITestStatsProgressControls(source: progress)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    action("Bewerten", "save") { changeRating(delete: false) }
                    action("Löschen", "delete") { changeRating(delete: true) }
                    action("Cachefehler", "break") { changeCache(damage: true) }
                    action("Wiederherstellen", "restore") { changeCache(damage: false) }
                    action("Ohne C", "removeC") { fixture.userStore.users.removeAll { $0.id == History.c.id } }
                    action("Daten korrigieren", "dates") { clearPreviousDates() }
                    action("Schmal", "narrow") { fixture.forcedWidth = 320 }
                    action("Breit", "wide") { fixture.forcedWidth = nil }
                }
            }
            .accessibilityIdentifier("shell.fixture.controls")
        }
        .font(.caption2)
        .dynamicTypeSize(.medium)
        .padding(3)
        .background(.bar)
    }

    private func action(_ label: String, _ id: String, perform: @escaping () -> Void) -> some View {
        Button(label, action: perform)
            .buttonStyle(.bordered)
            .frame(minHeight: 44)
            .accessibilityIdentifier("shell.fixture.year.\(id)")
    }

    private func changeRating(delete: Bool) {
        let store = fixture.movieStore
        let context = store.ratingWriteContext
        Task { @MainActor in
            let result: MovieRatingSaveResult
            if delete {
                result = await store.deleteRating(for: History.id(15), reviewerId: History.a.id, context: context)
            } else {
                result = await store.upsertRating(for: History.id(15),
                    rating: History.row(70, History.a, 3), context: context)
            }
            if result != .saved { failure = "Lokale Bewertung fehlgeschlagen" }
        }
    }

    private func clearPreviousDates() {
        let previous = [History.id(21), History.id(22), History.id(23), History.id(24)]
        fixture.movieStore.movies = fixture.movieStore.movies.map { film in
            var corrected = film
            if previous.contains(film.id) { corrected.watchedDate = nil }
            return corrected
        }
    }

    /// Keep the activation while exercising strict decoding in both directions.
    private func changeCache(damage: Bool) {
        #if targetEnvironment(simulator)
        let store = fixture.movieStore
        let resources = fixture.continuationResources
        guard AppShellUITestConfiguration.usesYearInReview, fixture.yearInReview != nil,
              store.persistence === resources.persistence,
              resources.rootURL == AppShellUITestConfiguration.rootURL,
              let group = store.currentGroupId, group == AppShellUITestFixture.groupA else {
            failure = "Keine isolierte Rückblicksitzung"
            return
        }
        let persistence = resources.persistence
        persistence.flushPendingWritesForTesting()
        let url = persistence.fileURLForTesting(kind: .watchedMovies, groupId: group)
        let session = resources.rootURL.resolvingSymlinksInPath().path
        guard url.resolvingSymlinksInPath().path.hasPrefix(session + "/") else {
            failure = "Unerwarteter Ablageort"
            return
        }
        let invalid = Data([0xFF])
        do {
            let bytes = try Data(contentsOf: url)
            if damage, cacheBackup == nil {
                cacheBackup = bytes
                try invalid.write(to: url, options: .atomic)
            } else if !damage, let saved = cacheBackup, bytes == invalid {
                try saved.write(to: url, options: .atomic)
                cacheBackup = nil
            } else {
                failure = "Unerwarteter Cachezustand"
                return
            }
            let previous = store.isApplyingCloudUpdate
            store.isApplyingCloudUpdate = true
            defer { store.isApplyingCloudUpdate = previous }
            store.loadMovieCaches(groupId: group)
            if (store.cacheLoadErrors[store.groupKey(group)] != nil) != damage {
                failure = "Unerwarteter Lesestatus"
            }
        } catch {
            failure = error.localizedDescription
        }
        #endif
    }
}
#endif

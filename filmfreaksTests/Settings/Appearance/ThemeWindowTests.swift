#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct ThemeWindowTests {
    @Test func sharedDisplayKeepsBothDestinationsAndOnlyTheOwningWindowCanRevokeExport() async throws {
        let stores = try CollectionExportTestStores()
        defer { try? stores.resources.dispose() }
        await stores.groups.refresh()
        stores.publish(watched: CollectionExportHistory.watched, backlog: CollectionExportHistory.backlog)
        stores.users.selectedUser = YearInReviewHistory.a
        let context = stores.movies.ratingWriteContext
        let memberActivation = stores.users.groupActivationID
        let group = stores.groups.discovery
        let film = try #require(stores.movies.movies.first { $0.id == YearInReviewHistory.id(15) })
        let otherFilm = try #require(stores.movies.movies.first { $0.id == YearInReviewHistory.id(11) })
        let pages = ThemeWindowPages(stores: stores)
        pages.display.applyPreset(.redCarpet)
        pages.display.colorScheme = .system
        pages.display.ratingDisplayMode = .fazitAverage

        let first = pages.editorShell
        let second = pages.exportShell
        first.activate(context: context)
        second.activate(context: context)
        first.apply(.movie(film.id), context: context)
        second.apply(.movie(otherFilm.id), context: context)
        second.movieCompactColumnBinding(context: context).wrappedValue = .sidebar
        second.apply(.settings, context: context)
        second.settingsPath = [.collectionExport]
        let detail = first.movieSplitDestinationBinding(context: context, showsColumns: false)
        let compact = second.movieSplitDestinationBinding(context: context, showsColumns: false)
        let wide = second.movieSplitDestinationBinding(context: context, showsColumns: true)

        let flow = try await startEditor(pages, film: film)
        let draft = try #require(flow.editor.draftRevision)
        let content = flow.editor.content
        let input = flow.editor.inputRevision
        let operation = flow.saveOperationID
        let saved = pages.disk.writes
        let editor = try pages.editorWindow(for: film, session: flow)
        defer { editor.close() }
        try await editor.show()
        let export = try pages.exportWindow()
        defer { export.close() }
        try await export.show()
        try await dataSafetyEventually("Die beiden Fenster müssen ihre eigenen Ziele anzeigen.") {
            pages.editorProbe.sample?.canvas == [27, 11, 20]
                && pages.exportProbe.sample?.canvas == [255, 244, 236]
                && second.collectionExport.opening != nil
        }
        let left = try #require(pages.editorProbe.sample)
        let right = try #require(pages.exportProbe.sample)
        try #require(left.identity != right.identity && left.hasRoot && right.hasRoot)
        let opening = try #require(second.collectionExport.opening)
        defer { second.collectionExport.end(id: opening.id) }
        opening.configure(options: CollectionExportRevocation.sensitive, format: .csv(.comma),
                          generation: opening.generation)
        opening.prepare(generation: opening.generation)
        await opening.task?.value
        let preview = try #require(opening.preview)
        let token = opening.generation
        let version = try #require(opening.shareVersion(generation: token))
        try #require(preview.ratingCount == 20 && !opening.isConfirmed)
        try await dataSafetyEventually("Die vorbereitete Vorschau muss im zweiten Fenster erscheinen.") {
            pages.exportFrames.latest["export.preview.ratings"]?.isEmpty == false
                && pages.exportFrames.latest["export.edit"]?.isEmpty == false
        }

        for style in [AppearanceSurfaceStyle.driveIn, .redCarpet] {
            pages.display.surfaceStyle = style
            let dark = style == .driveIn ? [9, 22, 50] : left.canvas
            let light = style == .driveIn ? [255, 243, 214] : right.canvas
            try await dataSafetyEventually("Beide offenen Ziele müssen dieselbe Stiländerung übernehmen.") {
                pages.editorProbe.sample?.canvas == dark && pages.exportProbe.sample?.canvas == light
            }
            #expect(pages.editorProbe.sample?.identity == left.identity)
            #expect(pages.exportProbe.sample?.identity == right.identity)
            #expect(pages.editorProbe.sample?.owner == ObjectIdentifier(pages.display))
            #expect(pages.exportProbe.sample?.owner == ObjectIdentifier(pages.display))
            #expect(editor.appearances == 1 && editor.departures == 0)
            #expect(export.appearances == 1 && export.departures == 0)
            #expect(first.context == context && second.context == context)
            #expect(first.selectedTab == .movies && first.presentation == .rating(flow.request))
            #expect(second.selectedTab == .settings && second.settingsPath == [.collectionExport])
            #expect(detail.wrappedValue?.movieID == film.id && compact.wrappedValue == nil)
            #expect(wide.wrappedValue?.movieID == otherFilm.id && second.movieCompactColumn == .sidebar)
            #expect(stores.movies.ratingWriteContext == context && stores.groups.discovery == group)
            #expect(stores.users.selectedUser?.id == YearInReviewHistory.a.id)
            #expect(stores.users.groupActivationID == memberActivation)
            #expect(pages.display.ratingDisplayMode == .fazitAverage)
            #expect(flow.editor.draftRevision == draft && flow.editor.inputRevision == input)
            #expect(flow.editor.content == content && flow.editor.hasPendingChanges)
            #expect(flow.saveOperationID == operation && !flow.shouldDismiss && !flow.hasDeparted)
            #expect(pages.disk.writes == saved && pages.writes.value == 1)
            #expect(second.collectionExport.opening === opening && opening.preview == preview)
            #expect(opening.generation == token && opening.shareVersion(generation: token) == version)
            #expect(!opening.isConfirmed && opening.file(generation: token) == nil)
        }

        // The same ID has no authority in the other window. Actual departure revokes it.
        first.collectionExport.end(id: opening.id)
        #expect(opening.shareVersion(generation: token) == version)
        second.selectedTab = .club
        #expect(second.collectionExport.opening == nil && opening.preview == nil)
        #expect(first.presentation == .rating(flow.request) && flow.editor.draftRevision == draft)
    }

    private func startEditor(_ pages: ThemeWindowPages, film: Movie) async throws -> MovieRatingFlowSession {
        let stores = pages.stores
        let clock = RatingCoordinatorTestClock()
        clock.now = YearInReviewHistory.now
        let drafts = RatingDraftStore(rootURL: stores.resources.rootURL, fileAccess: pages.disk,
                                      timing: clock, debounce: 600)
        let context = stores.movies.ratingWriteContext
        let request = MovieRatingFlowRequest(movieId: film.id, writeContext: context, entry: .ownRating)
        pages.editorShell.apply(.rating(request), context: context)
        let flow = MovieRatingFlowSession(request: request, draftStore: drafts)
        await flow.activate(movieStore: stores.movies, userStore: stores.users)
        try #require(flow.editor.canEdit)
        flow.editor.editComment("Ein lokaler Entwurf im anderen Fenster")
        return flow
    }
}
#endif

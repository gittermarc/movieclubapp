#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct MovieRatingEditorThemeTests {
    @Test func openSheetKeepsUnsavedRevisionAndOriginalWriteAuthority() async throws {
        let f = try RatingContinuationTestFixture()
        defer { f.dispose() }
        let session = await f.makeSession()
        let editor = session.editor
        f.resources.defaults.set(true, forKey: "MovieRatingCriteriaExpanded")
        let input = RatingQualityLayoutSupport.rating()
        let text = try #require(input.comment)
        editor.editComment(text)
        editor.editScores(input.scores)
        editor.editFazit(8)
        let context = try #require(editor.context)
        let content = editor.content
        let revision = editor.inputRevision
        let draft = try #require(editor.draftRevision)
        let token = session.saveOperationID
        let profile = session.profileRevision
        let movies = f.movies.movies
        let writes = f.draftFiles.writes
        try #require(editor.hasPendingChanges && content.scores.count == 7)
        let display = DisplaySettings.transient()
        display.applyPreset(.redCarpet)
        let probe = AppearanceHostProbe()
        let avatars = MemberAvatarImageClient(
            fileURL: { _, _ in URL(fileURLWithPath: "/rating-theme-no-file-access/avatar") },
            cache: MemberAvatarImageCache(read: { _ in throw URLError(.cancelled) }))
        let page = MovieRatingsSheetView(movie: .constant(f.initialMovies[0]), draftEditor: editor,
            onClose: { Issue.record("Unerwartetes Schließen"); return false },
            onEdit: { Issue.record("Unerwartete Eingabe") }, eligibleMembers: [f.member, f.namesake],
            onSelectMember: { _ in Issue.record("Unerwarteter Profilwechsel"); return false },
            uiDefaults: f.resources.defaults,
            continuation: .init(remainingCount: 2, isRunning: true, isBusy: false),
            onSaveAndContinue: { Issue.record("Unerwartete Fortsetzung") },
            onSave: { Issue.record("Unerwartete Abgabe") })
            .background { AppearanceHostedPage(sink: probe).hidden() }
            .environmentObject(f.users)
            .environmentObject(f.movies)
            .environment(\.memberAvatarImageClient, avatars)
            .environment(\.cachedImageClient, CachedImageClient(load: { _, _ in throw URLError(.cancelled) }))
            .movieClubAppearance(display)
            .environment(\.colorScheme, .dark)
        let host = try SettledHostingWindow(rootView: page, viewport: CGSize(width: 320, height: 640))
        defer { host.close() }
        try await host.show()
        try await dataSafetyEventually("TMC_RATING:initial Red Carpet muss sichtbar sein.") {
            probe.sample?.canvas == [27, 11, 20]
        }
        let before = try #require(probe.sample)
        for style in [AppearanceSurfaceStyle.driveIn, .redCarpet] {
            display.surfaceStyle = style
            let expected = style == .driveIn ? [9, 22, 50] : before.canvas
            try await dataSafetyEventually("TMC_RATING:switch Die Palette muss im selben Fenster wechseln.") {
                probe.sample?.canvas == expected
            }
            host.view.layoutIfNeeded()
            #expect(probe.sample?.identity == before.identity)
            #expect(host.appearances == 1 && host.departures == 0)
            #expect(session.editor === editor)
            #expect(session.saveOperationID == token && session.profileRevision == profile)
            #expect(editor.context == context && f.users.selectedUser?.id == f.member.id)
            #expect(editor.content == content && editor.hasPendingChanges)
            #expect(editor.inputRevision == revision && editor.draftRevision == draft)
            #expect(f.resources.defaults.bool(forKey: "MovieRatingCriteriaExpanded"))
            #expect(!session.shouldDismiss && !session.hasDeparted)
            #expect(f.draftFiles.writes == writes && f.journal.writes.isEmpty)
            #expect(f.movies.movies == movies)
        }
    }

    @Test func expandedCriteriaAndMissingScoresFitAtMaximumType() throws {
        let resources = DataSafetyResources(component: "rating-editor-theme")
        defer { try? resources.dispose() }
        resources.defaults.set(true, forKey: "MovieRatingCriteriaExpanded")
        for textOnly in [true, false] {
            let input = RatingQualityLayoutSupport.rating(textOnly: textOnly)
            let form = MovieDetailRatingInputSection(hasSelectedUser: true,
                localScores: .constant(input.scores), localComment: .constant(input.comment ?? ""),
                localFazitScore: .constant(input.fazitScore), uiDefaults: resources.defaults)
            try checkWidths(form)
        }
        #expect(resources.defaults.bool(forKey: "MovieRatingCriteriaExpanded"))
    }

    @Test func bothSaveActionsRemainInTheInsetWhileBusyAndReady() async throws {
        let f = try RatingContinuationTestFixture()
        defer { f.dispose() }
        let session = await f.makeSession()
        session.editor.editComment("Stark!")
        for busy in [false, true] {
            let bar = MovieRatingSaveBar(editor: session.editor, isContextCurrent: true,
                isBusy: busy, feedbackText: nil, onSave: { Issue.record("Abgabe") },
                continuation: .init(remainingCount: busy ? 2 : 0, isRunning: true, isBusy: busy),
                onSaveAndContinue: { Issue.record("Fortsetzung") })
            try checkWidths(bar)
            for preset in [DisplaySettings.AppearancePreset.redCarpet, .driveIn] {
                let display = DisplaySettings.transient()
                display.applyPreset(preset)
                let host = UIHostingController(rootView: bar.modifier(MovieDetailAppearance())
                    .environmentObject(display)
                    .environment(\.colorScheme, display.preferredColorScheme ?? .light)
                    .environment(\.dynamicTypeSize, .accessibility5))
                let fit = host.sizeThatFits(in: CGSize(width: 300, height: 210))
                #expect(fit.width > 0 && fit.width <= 301)
                #expect(fit.height >= 88 && fit.height <= 211)
            }
        }
        #expect(f.journal.writes.isEmpty && session.editor.hasPendingChanges)
    }

    private func checkWidths<V: View>(_ view: V) throws {
        for preset in [DisplaySettings.AppearancePreset.redCarpet, .driveIn] {
            let display = DisplaySettings.transient()
            display.applyPreset(preset)
            let page = view.modifier(MovieDetailAppearance())
                .environmentObject(display)
                .environment(\.colorScheme, display.preferredColorScheme ?? .light)
            for size in [DynamicTypeSize.large, .accessibility5] {
                let fit = try RatingQualityLayoutSupport.measure(page, width: 288,
                    size: size, opaque: size.isAccessibilitySize)
                #expect(fit.width > 0 && fit.width <= 289)
                #expect(fit.height.isFinite && fit.height >= 44)
            }
        }
    }
}
#endif

import Foundation
internal import SwiftUI
import UIKit
import Testing
@testable import filmfreaks

@MainActor
struct RatingContinuationLayoutTests {
    @Test func bothSaveActionsFitNarrowAndAccessibilityWidthsWithoutMutatingAnyDomainData() async throws {
        let f = try RatingContinuationTestFixture()
        defer { f.dispose() }
        let session = await f.makeSession()
        session.editor.editComment("Noch nicht abgegeben")
        let original = f.movies.movies
        let inputRevision = session.editor.inputRevision
        let regular = measure(session.editor, width: 300, size: .large)
        let accessible = measure(session.editor, width: 300, size: .accessibility5)
        let wide = measure(session.editor, width: 1_024, size: .large)
        #expect(regular.width <= 300.5 && regular.height.isFinite && regular.height >= 44)
        #expect(accessible.width <= 300.5 && accessible.height.isFinite && accessible.height > regular.height)
        #expect(wide.width <= 1_024.5 && wide.height.isFinite)
        #expect(f.movies.movies == original)
        #expect(session.editor.inputRevision == inputRevision)
        #expect(f.journal.writes.isEmpty)
    }

    private func measure(_ editor: RatingDraftEditor, width: CGFloat, size: DynamicTypeSize) -> CGSize {
        let host = UIHostingController(rootView: MovieRatingSaveBar(editor: editor,
            isContextCurrent: true, isBusy: false, feedbackText: nil, onSave: {},
            continuation: .init(remainingCount: 2, isRunning: true, isBusy: false), onSaveAndContinue: {})
            .environment(\.dynamicTypeSize, size))
        return host.sizeThatFits(in: CGSize(width: width, height: 50_000))
    }
}

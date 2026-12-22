#if DEBUG
import Foundation

/// Compare actual instances, activation, submission authority and file boundaries
/// inside the isolated process. Do not publish IDs, text or paths to XCTest.
nonisolated struct RatingEditorThemeSnapshot: Equatable {
    private let sessionID: ObjectIdentifier
    private let editorID: ObjectIdentifier
    private let requestID: UUID
    private let profile: UUID
    private let memberGroupActivation: UUID
    private let saveToken: UUID
    private let input: UUID
    private let draft: UUID?
    private let context: RatingDraftEditorContext?
    private let content: RatingDraftContent
    private let libraryRevision: UInt64
    private let cacheWrites: Int
    private let draftMutations: Int

    @MainActor
    init(session: MovieRatingFlowSession, fixture: RatingDraftUITestFixture) {
        let editor = session.editor
        sessionID = ObjectIdentifier(session)
        editorID = ObjectIdentifier(editor)
        requestID = session.request.id
        profile = session.profileRevision
        memberGroupActivation = fixture.userStore.groupActivationID
        saveToken = session.saveOperationID
        input = editor.inputRevision
        draft = editor.draftRevision
        context = editor.context
        content = editor.content
        libraryRevision = fixture.movieStore.libraryRevision
        cacheWrites = fixture.cacheWrites
        draftMutations = fixture.draftMutations
    }
}
#endif

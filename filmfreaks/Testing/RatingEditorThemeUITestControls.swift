#if DEBUG
import Foundation
internal import SwiftUI

/// Replaces the fixture menu so a change needs no popover or focus transfer.
/// Only the phase and write counts cross the accessibility boundary.
@MainActor
struct RatingEditorThemeUITestControls: View {
    @EnvironmentObject private var fixture: RatingDraftUITestFixture
    @EnvironmentObject private var display: DisplaySettings
    @MovieDetailTheme private var theme
    @ObservedObject var session: MovieRatingFlowSession
    @State private var baseline: RatingEditorThemeSnapshot?
    @State private var status = "waiting"

    var body: some View {
        let style = theme.palette?.style
        let revision = session.editor.draftRevision
        let phase = "\(style?.rawValue ?? "missing")|\(status)"
        Button("Design wechseln") {
            if baseline == nil { baseline = snapshot }
            status = "waiting"
            display.applyPreset(style == .redCarpet ? .driveIn : .redCarpet)
        }
        .disabled(status != "ready" && status != "stable")
        .dynamicTypeSize(.large)
        .frame(minHeight: 44)
        .accessibilityIdentifier("rating.fixture.editor.theme")
        .accessibilityValue(Text(verbatim: "\(phase)|\(fixture.draftMutations)|\(fixture.cacheWrites)"))
        .task(id: ProbeKey(style: style, revision: revision)) {
            await verify(revision: revision)
        }
    }

    private nonisolated struct ProbeKey: Equatable, Sendable {
        let style: AppearanceSurfaceStyle?
        let revision: UUID?
    }

    private var snapshot: RatingEditorThemeSnapshot {
        RatingEditorThemeSnapshot(session: session, fixture: fixture)
    }

    private func verify(revision: UUID?) async {
        status = "waiting"
        if session.request.entry == .groupRatings {
            status = "reading"
            return
        }
        let editor = session.editor
        guard let revision, let key = editor.context?.key, !editor.content.comment.isEmpty else { return }
        // Wait beyond the ordinary 300 ms debounce, then verify the exact revision
        // on the fixture's serial disk queue. Never flush or stage from the probe.
        do {
            try await Task.sleep(for: .milliseconds(450))
            for _ in 0..<20 {
                try Task.checkCancellation()
                let draft = try await fixture.draftStore.disk.load(key: key)
                try Task.checkCancellation()
                if draft?.revision == revision, draft?.content == editor.content {
                    guard session.context(movieStore: fixture.movieStore, userStore: fixture.userStore) == editor.context,
                          editor.canSubmit, !session.hasDeparted, session.feedbackText == nil,
                          fixture.submittedPrimaryRating == nil else {
                        status = "inactive"
                        return
                    }
                    if let baseline {
                        status = snapshot == baseline ? "stable" : "changed"
                    } else {
                        status = "ready"
                    }
                    return
                }
                try await Task.sleep(for: .milliseconds(100))
            }
            status = "missingDraft"
        } catch {
            if !Task.isCancelled { status = "readError" }
        }
    }
}
#endif

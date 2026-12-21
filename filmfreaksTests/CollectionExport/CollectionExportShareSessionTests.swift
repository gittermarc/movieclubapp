#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct CollectionExportShareSessionTests {
    @Test func aPreparedFileOutsideTheSettingsWindowCannotAuthorizeSharing() async throws {
        try await CollectionExportShareRig.check { rig in
            let other = rig.stores.openExport()
            defer { other.close() }
            other.prepare(generation: other.generation)
            await other.task?.value
            try #require(other.preview != nil)
            let anchor = CollectionExportShareAnchor(handoff: rig.handoff, originID: other.id) { _ in true }
            other.share.start(opening: other, generation: other.generation,
                              anchor: anchor, handoff: rig.handoff, presenter: rig.presenter)
            #expect(rig.factories == 0 && rig.handoff.activeSessionID == nil)
            #expect(!other.isConfirmed && !other.share.busy)
        }
    }

    @Test func twoTapsReserveOneAttemptAndOnlyActualRemovalReleasesIt() async throws {
        try await CollectionExportShareRig.check { rig in
            let opening = rig.opening
            let generation = opening.generation
            let preview = try #require(opening.preview)
            rig.tap()
            let reservation = try #require(rig.handoff.activeSessionID)
            rig.tap()
            let sheet = try await rig.mounted()
            rig.tap()
            #expect(rig.factories == 1 && rig.sheets.count == 1)
            sheet.events.complete(.cancelled)
            sheet.events.complete(.finished)
            rig.handoff.cancelUnpresented(id: reservation)
            rig.tap()
            #expect(rig.handoff.activeSessionID == reservation && opening.share.busy)
            #expect(sheet.item.read() == nil && rig.factories == 1)
            sheet.remove()
            #expect(!opening.share.busy && opening.share.outcome == .cancelled)
            #expect(opening.preview == preview && opening.generation == generation)
            #expect(!opening.isConfirmed && opening.file(generation: generation) == nil)
            #expect(rig.handoff.activeSessionID == nil && rig.writes.value == 1)
            rig.tap()
            let replacement = try await rig.mounted(1)
            let second = try #require(rig.handoff.activeSessionID)
            #expect(reservation != second)
            sheet.events.didDismiss()
            sheet.events.complete(.failed)
            #expect(rig.handoff.activeSessionID == second && opening.share.busy)
            #expect(opening.share.outcome == nil && replacement.item.read() != nil)
            replacement.remove()
        }
    }

    @Test func refusalAndFailureNeedAnExplicitRetryOfTheSameFile() async throws {
        try await CollectionExportShareRig.check(format: .csv(.comma)) { rig in
            let opening = rig.opening
            let generation = opening.generation
            let preview = try #require(opening.preview)
            rig.attach = false
            rig.tap()
            try await dataSafetyEventually("Die abgelehnte Anzeige muss freigeben.") {
                rig.handoff.activeSessionID == nil
            }
            #expect(rig.factories == 1 && rig.sheets.isEmpty)
            #expect(opening.share.outcome == .failed && !opening.share.busy)
            #expect(!opening.isConfirmed && opening.preview == preview)

            rig.attach = true
            rig.tap()
            let first = try await rig.mounted()
            let file = try #require(opening.file(generation: generation))
            first.events.complete(.failed)
            first.events.complete(.finished)
            #expect(opening.share.busy && first.item.read() == nil)
            first.remove()
            #expect(opening.share.outcome == .failed && !opening.share.busy)
            #expect(!opening.isConfirmed && opening.preview == preview)
            #expect(rig.factories == 2 && rig.sheets.count == 1)

            rig.tap()
            let second = try await rig.mounted(1)
            let identical = second.item.read() == file.data
            #expect(identical && opening.generation == generation)
            #expect(rig.writes.value == 1 && rig.factories == 3)
            second.events.complete(.finished)
            second.remove()
            #expect(opening.share.outcome == .finished && opening.preview == nil)
        }
    }

    @Test func interactiveDismissalPermitsALateResultOnlyForTheUnreplacedAttempt() async throws {
        try await CollectionExportShareRig.check { rig in
            let opening = rig.opening
            rig.tap()
            let first = try await rig.mounted()
            try #require(first.item.read() != nil)
            first.remove()
            #expect(rig.handoff.activeSessionID == nil && opening.share.outcome == nil)
            #expect(opening.share.closedWithoutResult)
            #expect(!opening.share.busy && !opening.isConfirmed)
            #expect(first.item.read() == nil && opening.preview != nil)
            rig.tap()
            let second = try await rig.mounted(1)
            first.events.complete(.finished)
            #expect(!opening.share.closedWithoutResult)
            #expect(opening.share.busy && opening.share.outcome == nil)
            #expect(second.dismissals == 0 && opening.preview != nil)
            try #require(second.item.read() != nil)
            second.remove()
            second.events.complete(.finished)
            second.events.complete(.failed)
            #expect(opening.share.outcome == .finished && !opening.share.busy)
            #expect(!opening.share.closedWithoutResult)
            #expect(opening.options == CollectionExportOptions() && opening.preview == nil)
            #expect(rig.handoff.activeSessionID == nil && rig.writes.value == 1)
        }
    }

    @Test func aLateOutcomeCannotAlterANewGeneration() async throws {
        try await CollectionExportShareRig.check { rig in
            rig.tap()
            let first = try await rig.mounted()
            try #require(first.item.read() != nil)
            first.remove()
            let opening = rig.opening
            opening.discard(generation: opening.generation)
            try await rig.prepare(.csv(.semicolon))
            let token = opening.generation
            first.events.complete(.finished)
            #expect(opening.share.outcome == nil && opening.generation == token)
            #expect(opening.preview?.format == .csv(.semicolon))
            #expect(!opening.isConfirmed && rig.factories == 1)
        }
    }
}
#endif

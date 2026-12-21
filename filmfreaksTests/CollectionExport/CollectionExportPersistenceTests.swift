#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct CollectionExportPersistenceTests {
    @Test func publishedRowsSurviveDraftRejectionDeletionAndColdStarts() async throws {
        try await CollectionExportPersistenceFixture.run { rig in
            try await rig.read(nil, format: .json)
            let first = try await rig.upsert("Erster Text", score: nil)
            try await rig.read(first, format: .csv(.comma))
            let edited = try await rig.upsert("Zweiter Text,\nmit Absatz", score: 8)
            try await rig.read(edited, format: .json)
            let draft = try await rig.checkpoint(over: edited)
            try await rig.read(edited, format: .csv(.semicolon))

            let upsert = try rig.pending(.upsert)
            try await rig.rejectDeletion()
            try rig.checkPending(upsert)
            try await rig.read(edited, format: .json)
            try await rig.restart(with: draft)
            try rig.checkPending(upsert)
            try await rig.read(edited, format: .csv(.comma))

            let deletion = try await rig.delete()
            try await rig.read(nil, format: .json)
            try await rig.restart(with: draft)
            try rig.checkPending(deletion)
            try rig.requireOldCache(edited)
            try await rig.read(nil, format: .csv(.semicolon))
        }
    }

    @Test func preparationCancellationAndFailureLeaveOfflineQueuesUntouched() async throws {
        try await CollectionExportPersistenceFixture.run { rig in
            let row = try await rig.upsert("Veröffentlicht", score: 7)
            _ = try await rig.checkpoint(over: row)
            try await rig.interruptPreparation(cancel: true)
            try await rig.interruptPreparation(cancel: false)
            try await rig.read(row, format: .json, outcome: .cancelled)
            try await rig.read(row, format: .csv(.comma), outcome: .failed)
            try await rig.read(row, format: .csv(.semicolon))
        }
    }
}
#endif

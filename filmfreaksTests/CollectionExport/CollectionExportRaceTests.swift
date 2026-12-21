#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportRaceTests {
    @Test func explicitStartDoubleTapAndRepeatedReadUseOneWriterCall() async throws {
        let rig = try await CollectionExportRaceSetup()
        defer { try? rig.stores.resources.dispose() }
        let clockReads = TestEventCounter()
        let instant = try CollectionExportProjectionFixture.time()
        let opening = CollectionExportOpening(
            movies: rig.stores.movies, users: rig.stores.users, groups: rig.stores.groups,
            expected: rig.stores.movies.ratingWriteContext,
            time: {
                clockReads.increment()
                return instant
            },
            writer: rig.gate.writer, byteLimit: CollectionExportFile.defaultByteLimit, ownsTarget: { _ in true }
        )
        defer { opening.close() }
        #expect(opening.state == .initial)
        #expect(opening.options == CollectionExportOptions())
        #expect(opening.format == .json)
        opening.configure(options: rig.sensitive, format: .csv(.comma), generation: opening.generation)
        let button = opening.generation
        #expect(opening.task == nil)
        #expect(opening.preview == nil)
        #expect(clockReads.value == 0)
        await rig.expectCalls([], peak: 0, cancelledFirst: false)

        let task = try await rig.startAndHold(opening)
        let request = opening.generation
        #expect(request != button)
        opening.prepare(generation: button)
        opening.prepare(generation: request)
        #expect(opening.task == task)
        #expect(opening.generation == request)
        #expect(clockReads.value == 1)
        #expect(opening.state == .working)
        #expect(!opening.confirm(generation: request))
        #expect(opening.file(generation: request) == nil)
        await rig.gate.release()
        await task.value

        #expect(opening.task == nil)
        #expect(opening.file(generation: request) == nil)
        #expect(!opening.confirm(generation: button))
        #expect(opening.confirm(generation: request))
        let first = try #require(opening.file(generation: request))
        opening.configure(options: rig.sensitive, format: .csv(.comma), generation: request)
        opening.prepare(generation: request)
        #expect(opening.task == nil)
        #expect(opening.generation == request)
        #expect(opening.file(generation: request) == first)
        #expect(clockReads.value == 1)
        await rig.expectCalls([.csv(.comma)], peak: 1, cancelledFirst: false)
    }

    @Test(arguments: [false, true])
    func explicitCancellationRejectsLateBytesAndErrors(failLate: Bool) async throws {
        let rig = try await CollectionExportRaceSetup()
        defer { try? rig.stores.resources.dispose() }
        let opening = rig.open()
        defer { opening.close() }
        let task = try await rig.startAndHold(opening)
        let request = opening.generation
        opening.cancel(generation: request)
        let cancelled = opening.generation
        #expect(cancelled != request)
        #expect(opening.state == .cancelled)
        await rig.gate.release(failure: failLate ? .encodingFailed : nil)
        await task.value
        opening.prepare(generation: request)
        #expect(opening.generation == cancelled)
        #expect(opening.state == .cancelled)
        #expect(opening.task == nil)
        #expect(opening.preview == nil)
        #expect(!opening.confirm(generation: request))
        #expect(opening.file(generation: request) == nil)
        await rig.expectCalls([.json], peak: 1, cancelledFirst: true)
    }

    @Test(arguments: [false, true])
    func rapidReplacementKeepsOnlyTheLastExplicitRequest(failLate: Bool) async throws {
        let rig = try await CollectionExportRaceSetup()
        defer { try? rig.stores.resources.dispose() }
        let opening = rig.open()
        defer { opening.close() }
        opening.configure(options: rig.sensitive, format: .csv(.semicolon), generation: opening.generation)
        let drain = try await rig.startAndHold(opening)
        let obsolete = opening.generation
        let formats: [CollectionExportFormat] = [.json, .csv(.semicolon), .csv(.comma)]
        for _ in 0..<12 {
            for format in formats {
                opening.configure(options: CollectionExportOptions(), format: format, generation: opening.generation)
                opening.prepare(generation: opening.generation)
            }
        }
        let latest = opening.generation
        opening.cancel(generation: obsolete)
        opening.configure(options: rig.sensitive, format: .json, generation: obsolete)
        #expect(opening.generation == latest)
        #expect(opening.task == drain)
        #expect(opening.state == .working)
        #expect(opening.preview == nil)
        await rig.gate.release(failure: failLate ? .encodingFailed : nil)
        await drain.value
        #expect(opening.generation == latest)
        #expect(opening.task == nil)
        #expect(!opening.confirm(generation: obsolete))
        #expect(opening.confirm(generation: latest))
        let file = try #require(opening.file(generation: latest))
        let result = try CollectionExportCSVReader.document(file.data, delimiter: 44)
        #expect(result.films.count == 12)
        #expect(result.films.allSatisfy { $0.ratings.isEmpty })
        #expect(!result.selection.comments)
        #expect(opening.preview?.format == .csv(.comma))
        await rig.expectCalls([.csv(.semicolon), .csv(.comma)], peak: 1, cancelledFirst: true)
    }

    @Test func aFieldEditCancelsTheQueuedRequestWithoutImplicitlyStartingAnother() async throws {
        let rig = try await CollectionExportRaceSetup()
        defer { try? rig.stores.resources.dispose() }
        let opening = rig.open()
        defer { opening.close() }
        let drain = try await rig.startAndHold(opening)
        opening.configure(options: rig.sensitive, format: .csv(.comma), generation: opening.generation)
        opening.prepare(generation: opening.generation)
        let queued = opening.generation
        var reduced = rig.sensitive
        reduced.setComments(false)
        opening.configure(options: reduced, format: .csv(.comma), generation: queued)
        #expect(opening.generation != queued)
        #expect(opening.state == .initial)
        await rig.gate.release()
        await drain.value
        #expect(opening.options == reduced)
        #expect(opening.state == .initial)
        #expect(opening.task == nil)
        #expect(opening.preview == nil)
        #expect(!opening.confirm(generation: queued))
        await rig.expectCalls([.json], peak: 1, cancelledFirst: true)
    }
}
#endif

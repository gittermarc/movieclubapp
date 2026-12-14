#if DEBUG
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct PerformanceCachesTests {
    @Test(arguments: [false, true])
    func firstReadDistinguishesLocalSourceFromDiskAndSecondReadReusesBitmaps(disk: Bool) async throws {
        let session = DataSafetyResources(component: "cache-performance")
        defer { try? session.dispose() }
        let preparation = PerformanceCaches(root: session.rootURL)
        try await preparation.prepare(disk: disk)
        await #expect(throws: PerformanceCaches.Failure.self) {
            try await preparation.sample(warm: false)
        }

        let reopened = PerformanceCaches(root: session.rootURL)
        try reopened.validatePrepared(disk: disk)
        #expect(throws: PerformanceCaches.Failure.self) { try reopened.validatePrepared(disk: !disk) }
        await #expect(throws: PerformanceCaches.Failure.self) { try await reopened.sample(warm: true) }

        // With disk prefill the very same shell client and the separate probes
        // must still succeed after their fixture transport loses every file.
        if disk {
            try FileManager.default.moveItem(
                at: session.rootURL.appendingPathComponent("PerformanceCaches/Sources"),
                to: session.rootURL.appendingPathComponent("offline"))
        }
        let path = try #require(PerformanceCollection.posterPaths.first)
        let url = try #require(MovieMetadataPresentation.posterURL(path: path, width: .w185))
        let target = try #require(ImagePixelSize(pixelsWide: 96, pixelsHigh: 144))
        guard case .bitmap(let bitmap) = try await reopened.imageClient.load(url, target) else {
            Issue.record("Der Shell-Client muss ein tatsächlich dekodiertes Bild liefern.")
            return
        }
        #expect(bitmap.byteCost > 0)
        let first = try await reopened.sample(warm: false)
        let second = try await reopened.sample(warm: true)
        let expected = disk ? 0.0 : 16.0
        #expect(first["imageSourceCalls"] == expected)
        #expect(first["metadataSourceCalls"] == expected)
        #expect(first["imageRAMHits"] == 0)
        #expect(second["imageSourceCalls"] == 0)
        #expect(second["metadataSourceCalls"] == 0)
        #expect(second["imageRAMHits"] == 16)
        for sample in [first, second] {
            for key in ["imageMS", "metadataMS"] {
                let raw = try #require(sample[key])
                #expect(raw.isFinite && raw >= 0)
            }
        }
        await #expect(throws: PerformanceCaches.Failure.self) { try await reopened.sample(warm: true) }
    }

    @Test func unpreparedSessionCannotGenerateSourcesDuringSampling() async throws {
        let session = DataSafetyResources(component: "cache-unprepared")
        defer { try? session.dispose() }
        let caches = PerformanceCaches(root: session.rootURL)
        await #expect(throws: (any Error).self) { try await caches.sample(warm: false) }
        let path = session.rootURL.appendingPathComponent("PerformanceCaches").path
        #expect(!FileManager.default.fileExists(atPath: path))
    }
}
#endif

#if DEBUG
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct PerformanceCollectionInvalidationTests {
    private let group = "performance-group"

    @Test func aMeasuredLaunchNeverPreparesMissingDataOrRepairsAnEmptyFile() throws {
        let resources = DataSafetyResources(component: "performance-missing")
        defer { try? resources.dispose() }
        let url = PerformanceCollection.manifestURL(resources)
        #expect(throws: (any Error).self) {
            try PerformanceCollection.validate(count: 100, groupID: group, resources: resources)
        }
        #expect(!FileManager.default.fileExists(atPath: url.path))
        try PerformanceCollection.prepare(count: 100, groupID: group, resources: resources)
        try resources.persistence.saveMoviesImmediately([], groupId: group)
        #expect(throws: PerformanceCollection.Failure.manifestMismatch) {
            try PerformanceCollection.validate(count: 100, groupID: group, resources: resources)
        }
        #expect(throws: PerformanceCollection.Failure.manifestMismatch) {
            try PerformanceCollection.prepare(count: 100, groupID: group, resources: resources)
        }
        let emptyMovies = try resources.persistence.loadMoviesStrict(groupId: group)
        #expect(emptyMovies.isEmpty)
    }

    @Test func anotherGroupCountOrDataVersionCannotReuseOrReplaceTheSession() throws {
        let resources = DataSafetyResources(component: "performance-manifest")
        defer { try? resources.dispose() }
        #expect(throws: PerformanceCollection.Failure.invalidRequest) {
            try PerformanceCollection.prepare(count: 50, groupID: group, resources: resources)
        }
        try PerformanceCollection.prepare(count: 100, groupID: group, resources: resources)
        let manifest = PerformanceCollection.manifestURL(resources)
        #expect(throws: PerformanceCollection.Failure.manifestMismatch) {
            try PerformanceCollection.validate(count: 1_000, groupID: group, resources: resources)
        }
        #expect(throws: PerformanceCollection.Failure.manifestMismatch) {
            try PerformanceCollection.prepare(count: 100, groupID: "different", resources: resources)
        }
        let data = try Data(contentsOf: manifest)
        let object = try JSONSerialization.jsonObject(with: data)
        var stale = try #require(object as? [String: Any])
        stale["version"] = 0
        let bytes = try JSONSerialization.data(withJSONObject: stale)
        try bytes.write(to: manifest, options: .atomic)
        #expect(throws: PerformanceCollection.Failure.manifestMismatch) {
            try PerformanceCollection.prepare(count: 100, groupID: group, resources: resources)
        }
        let unchanged = try Data(contentsOf: manifest)
        #expect(unchanged == bytes)
        try FileManager.default.removeItem(at: manifest)
        #expect(throws: PerformanceCollection.Failure.existingData) {
            try PerformanceCollection.prepare(count: 100, groupID: group, resources: resources)
        }
        #expect(!FileManager.default.fileExists(atPath: manifest.path))
    }
}
#endif

import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCalendarHistoryFileTests {
    @Test func missingReadAndConstructionCreateNoDirectory() throws {
        let root = temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let persistence = MovieNightCalendarFileHistoryPersistence(rootURL: root)
        #expect(!FileManager.default.fileExists(atPath: root.path))
        #expect(try persistence.load() == nil)
        #expect(!FileManager.default.fileExists(atPath: root.path))
        #expect(persistence.fileURL.lastPathComponent == "calendarHistory-v1.json")
        #expect(persistence.fileURL.deletingLastPathComponent().lastPathComponent == "personalPlanning")
    }

    @Test func atomicFileSaveAndReplacementSurviveNewAdapter() throws {
        let root = temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let persistence = MovieNightCalendarFileHistoryPersistence(rootURL: root)
        try persistence.save(Data("first".utf8))
        #expect(try Data(contentsOf: persistence.fileURL) == Data("first".utf8))
        try persistence.save(Data("second".utf8))
        let restarted = MovieNightCalendarFileHistoryPersistence(rootURL: root)
        #expect(try restarted.load() == Data("second".utf8))
    }

    @Test func fileBlockingParentMakesWriteThrowWithoutRemovingExistingBytes() throws {
        let root = temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let parent = root.appendingPathComponent("personalPlanning")
        let original = Data("unrelated existing file".utf8)
        try original.write(to: parent)
        let persistence = MovieNightCalendarFileHistoryPersistence(rootURL: root)
        #expect(throws: (any Error).self) { try persistence.save(Data("new".utf8)) }
        #expect(try Data(contentsOf: parent) == original)
    }

    @Test func directoryInPlaceOfHistoryIsAReadFailureAndCannotBeReplaced() throws {
        let root = temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let persistence = MovieNightCalendarFileHistoryPersistence(rootURL: root)
        try FileManager.default.createDirectory(at: persistence.fileURL, withIntermediateDirectories: true)
        #expect(throws: (any Error).self) { try persistence.load() }
        #expect(throws: (any Error).self) { try persistence.save(Data("replacement".utf8)) }
        var isDirectory: ObjCBool = false
        #expect(FileManager.default.fileExists(atPath: persistence.fileURL.path, isDirectory: &isDirectory))
        #expect(isDirectory.boolValue)
    }

    @Test func corruptRealFileIsPreservedByStore() throws {
        let root = temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let persistence = MovieNightCalendarFileHistoryPersistence(rootURL: root)
        let original = Data("broken history".utf8)
        try persistence.save(original)
        let store = MovieNightCalendarHistoryStore(persistence: persistence)
        let key = MovieNightCalendarHistoryKey(groupID: "A", memberID: UUID(), eventID: UUID())
        #expect(throws: MovieNightCalendarHistoryError.unreadable) { try store.latest(for: key) }
        #expect(try Data(contentsOf: persistence.fileURL) == original)
    }

    @Test func runtimeGuardPreventsReadsWritesAndDirectoryCreation() throws {
        let root = temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let persistence = MovieNightCalendarFileHistoryPersistence(rootURL: root, allowsAccess: { false })
        #expect(throws: MovieNightCalendarHistoryError.unavailable) { try persistence.load() }
        #expect(throws: MovieNightCalendarHistoryError.unavailable) { try persistence.save(Data()) }
        #expect(!FileManager.default.fileExists(atPath: root.path))
    }

    private func temporaryRoot() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("calendar-history-files-\(UUID())")
    }
}

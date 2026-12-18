import Foundation
import Testing
@testable import filmfreaks

struct MovieFeedbackFileBoundaryTests {
    private let archive: MovieFeedbackArchive
    private let a = MovieFeedbackScope(groupID: "A", memberID: MovieTasteClubFixture.id(1))
    private let film = MovieFeedbackEntry(movieID: 11, changeID: MovieTasteClubFixture.id(2))

    init() throws {
        try #require(DataSafetyRuntime.requiresIsolation)
        archive = MovieFeedbackArchive(root: DataSafetyRuntime.makeIsolatedRoot(component: "feedback-boundary"))
    }

    private func dispose() { try? FileManager.default.removeItem(at: archive.root) }

    @Test @MainActor func legacyDirectoryDeletionDoesNotConflateDefaultAndLocalFeedback() throws {
        let resources = DataSafetyResources(component: "feedback-legacy-group")
        defer { try? resources.dispose() }
        let disk = MovieFeedbackArchive(root: resources.rootURL)
        let local = MovieFeedbackScope(groupID: nil, memberID: a.memberID)
        let named = MovieFeedbackScope(groupID: "default", memberID: a.memberID)
        let otherMember = MovieFeedbackScope(groupID: "default", memberID: MovieTasteClubFixture.id(4))
        let legacy = GroupScopedStorage.groupDirectoryURL(root: resources.rootURL, groupId: nil)
        let alias = GroupScopedStorage.groupDirectoryURL(root: resources.rootURL, groupId: named.groupID)
        #expect(legacy.path == alias.path)
        try FileManager.default.createDirectory(at: legacy, withIntermediateDirectories: true)
        for scope in [local, named, otherMember, a] { try disk.write([film], for: scope) {} }
        resources.persistence.deleteGroupData(groupId: named.groupID)
        #expect(!FileManager.default.fileExists(atPath: legacy.path))
        let before = try disk.read(named)
        #expect(before.entries == [film])
        try disk.removeGroup(named.groupID)
        for scope in [local, named, otherMember, a] {
            let result = try disk.read(scope)
            #expect(result.exists == (scope.groupID != named.groupID))
        }
        try disk.removeGroup(nil)
        let remaining = try disk.read(a)
        #expect(remaining.entries == [film])
    }

    @Test func aLinkCannotRedirectReadsWritesRemovalOrControlFiles() throws {
        defer { dispose() }
        let files = FileManager.default
        let b = MovieFeedbackScope(groupID: "B", memberID: a.memberID)
        let target = archive.groupDirectory(b.groupID)
        try archive.write([film], for: b) {}
        try files.createSymbolicLink(at: archive.groupDirectory(a.groupID), withDestinationURL: target)
        #expect(throws: MovieFeedbackError.unavailable) { try archive.read(a) }
        #expect(throws: MovieFeedbackError.unavailable) { try archive.write([], for: a) {} }
        #expect(throws: MovieFeedbackError.unavailable) { try archive.removeGroup(a.groupID) }
        let marker = archive.controlDirectory.appendingPathComponent("access.json")
        let existed = try archive.controlFileExists(marker)
        #expect(!existed)
        try files.createDirectory(at: archive.controlDirectory, withIntermediateDirectories: true)
        try files.createSymbolicLink(at: marker, withDestinationURL: archive.url(for: b))
        #expect(throws: MovieFeedbackError.unavailable) { try archive.controlFileExists(marker) }
        #expect(throws: MovieFeedbackError.unavailable) { try archive.validateControlPath(archive.url(for: b)) }
        let kept = try archive.read(b)
        #expect(kept.entries == [film])
    }

    @Test func denialAndStaleWriteAreRejectedBeforeReplacement() throws {
        defer { dispose() }
        let prior = try archive.read(a)
        try archive.write([film], for: a, replacing: prior) {}
        #expect(throws: MovieFeedbackError.unconfirmed) {
            try archive.write([], for: a, replacing: prior) {}
        }
        #expect(throws: MovieFeedbackError.retired) {
            try archive.write([], for: a) { throw MovieFeedbackError.retired }
        }
        let kept = try archive.read(a)
        #expect(kept.entries == [film])
    }

    @Test func injectedReadWriteAndRemovalFailuresRequireRealConfirmation() throws {
        defer { dispose() }
        func disk(_ fault: FileFault) -> MovieFeedbackArchive {
            MovieFeedbackArchive(root: archive.root, files: fault)
        }
        try archive.write([film], for: a) {}
        for fault in [FileFault.unreadable, .falseAbsence] {
            #expect(throws: MovieFeedbackError.unavailable) { try disk(fault).read(a) }
            #expect(throws: MovieFeedbackError.unavailable) { try disk(fault).write([], for: a) {} }
        }
        #expect(throws: MovieFeedbackError.unconfirmed) { try disk(.beforeWrite).write([], for: a) {} }
        #expect(throws: MovieFeedbackError.unconfirmed) { try disk(.skippedRemoval).removeGroup(a.groupID) }
        let kept = try archive.read(a)
        #expect(kept.entries == [film])
        let cleared = try disk(.afterWrite).write([], for: a) {}
        #expect(cleared.entries.isEmpty && cleared.exists)
        let verified = try archive.read(a)
        #expect(verified == cleared)
    }

    private nonisolated enum FileFault: PersistenceFileAccess {
        case unreadable, falseAbsence, beforeWrite, afterWrite, skippedRemoval

        func readDataIfPresent(at url: URL) throws -> Data? {
            if self == .unreadable { throw CocoaError(.fileReadNoPermission) }
            if self == .falseAbsence { return nil }
            return try MovieFeedbackFiles().readDataIfPresent(at: url)
        }

        func writeDataAtomically(_ data: Data, to url: URL) throws {
            if self == .beforeWrite { throw CocoaError(.fileWriteNoPermission) }
            try MovieFeedbackFiles().writeDataAtomically(data, to: url)
            if self == .afterWrite { throw CocoaError(.fileWriteNoPermission) }
        }

        func removeDirectoryIfPresent(at url: URL) throws {
            if self == .skippedRemoval { return }
            try MovieFeedbackFiles().removeDirectoryIfPresent(at: url)
        }
    }
}

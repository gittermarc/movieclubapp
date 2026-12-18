import Foundation
import Testing
@testable import filmfreaks

struct MovieFeedbackArchiveTests {
    private let archive: MovieFeedbackArchive
    private let a = MovieFeedbackScope(groupID: "A", memberID: MovieTasteClubFixture.id(1))
    private let film = MovieFeedbackEntry(movieID: 11, changeID: MovieTasteClubFixture.id(2),
                                          title: "Lichtblick", year: 2020)

    init() throws {
        try #require(DataSafetyRuntime.requiresIsolation)
        archive = MovieFeedbackArchive(root: DataSafetyRuntime.makeIsolatedRoot(component: "feedback-files"))
    }

    private func dispose() { try? FileManager.default.removeItem(at: archive.root) }

    @Test func missingAndSavedEmptyAreDistinctAndOnlyOfflineFieldsSurvive() throws {
        defer { dispose() }
        let fresh = try archive.read(a)
        #expect(!fresh.exists && fresh.entries.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: archive.root.path))
        let other = MovieFeedbackEntry(movieID: 1, changeID: MovieTasteClubFixture.id(3))
        let saved = try archive.write([film, other], for: a, replacing: fresh) {}
        #expect(saved.entries == [other, film])

        let url = archive.url(for: a)
        let data = try Data(contentsOf: url)
        let json = try JSONSerialization.jsonObject(with: data)
        let document = try #require(json as? [String: Any])
        #expect(Set(document.keys) == ["version", "memberID", "groupID", "entries"])
        #expect(document["version"] as? Int == 1)
        let rows = try #require(document["entries"] as? [[String: Any]])
        try #require(rows.count == 2)
        #expect(Set(rows[0].keys) == ["movieID", "changeID"])
        #expect(Set(rows[1].keys) == ["movieID", "changeID", "title", "year"])

        let reopened = MovieFeedbackArchive(root: archive.root)
        let restored = try reopened.read(a)
        #expect(restored == saved)
        try reopened.write([], for: a, replacing: saved) {}
        let empty = try archive.read(a)
        #expect(empty.exists && empty.entries.isEmpty)
        #expect(FileManager.default.fileExists(atPath: url.path))
    }

    @Test func fixedGroupKeysAreCanonicalAndNeverInterpretedAsPaths() throws {
        defer { dispose() }
        typealias Archive = MovieFeedbackArchive
        let group = "BA8A5E7A-2CF6-45F6-9791-25A30F05B182"
        #expect(Archive.groupKey(" \n\(group) ") == Archive.groupKey(group.lowercased()))
        #expect(Archive.groupKey(" \n") == Archive.groupKey(nil))
        #expect(Archive.groupKey("süd") == Archive.groupKey("su\u{308}d"))
        let token = "group-37a8eec1ce19687d132fe29051dca629d164e2c4958ba141d5f4133a33f0688f"
        #expect(Archive.groupKey("default") == token)
        let ids: [String?] = [nil, "default", "local", "__local__", "A", "a", "../A", "x/y", "x%2Fy", "/"]
        let keys = ids.map { Archive.groupKey($0) }
        #expect(Set(keys).count == ids.count)
        for id in ids {
            let scope = MovieFeedbackScope(groupID: id, memberID: a.memberID)
            let components = archive.url(for: scope).pathComponents.suffix(4)
            #expect(Array(components) == ["MovieFeedback", "groups", Archive.groupKey(id),
                                          a.memberID.uuidString.lowercased() + ".json"])
            try archive.write([film], for: scope) {}
        }
        try archive.removeGroup("../A")
        for id in ids {
            let saved = try archive.read(MovieFeedbackScope(groupID: id, memberID: a.memberID))
            #expect(saved.exists == (id != "../A"))
        }
    }

    @Test func invalidNumbersAndDuplicateIdentitiesCannotReplaceAConfirmedFile() throws {
        defer { dispose() }
        let otherID = MovieTasteClubFixture.id(4)
        try archive.write([film], for: a) {}
        for row in [MovieFeedbackEntry(movieID: 0, changeID: otherID),
                    MovieFeedbackEntry(movieID: -1, changeID: otherID),
                    MovieFeedbackEntry(movieID: 11, changeID: otherID),
                    MovieFeedbackEntry(movieID: 21, changeID: film.changeID)] {
            #expect(throws: MovieFeedbackError.invalidEntry) {
                try archive.write([film, row], for: a) {}
            }
        }
        let restored = try archive.read(a)
        #expect(restored.entries == [film])
    }

    @Test func unknownCorruptOrMisboundInputIsPreservedByteForByte() throws {
        defer { dispose() }
        let local = MovieFeedbackScope(groupID: nil, memberID: a.memberID)
        let url = archive.url(for: local)
        let member = a.memberID.uuidString
        let row = #"{"movieID":11,"changeID":"\#(film.changeID.uuidString)"}"#
        let fixtures: [(String, MovieFeedbackError)] = [
            ("broken", .corrupt),
            (#"{"version":45,"futureStructure":true}"#, .unsupportedVersion(45)),
            (#"{"version":1,"memberID":"\#(member)","entries":[]}"#, .corrupt),
            (#"{"version":1,"groupID":"","memberID":"\#(member)","entries":[]}"#, .identityMismatch),
            (#"{"version":1,"groupID":"default","memberID":"\#(member)","entries":[]}"#, .identityMismatch),
            (#"{"version":1,"groupID":null,"memberID":"\#(film.changeID.uuidString)","entries":[]}"#, .identityMismatch),
            (#"{"version":1,"groupID":null,"memberID":"\#(member)","entries":[\#(row),\#(row)]}"#, .corrupt)
        ]
        for (text, failure) in fixtures {
            let bytes = Data(text.utf8)
            try archive.files.writeDataAtomically(bytes, to: url)
            #expect(throws: failure) { try archive.read(local) }
            #expect(throws: failure) { try archive.write([], for: local) {} }
            let preserved = try Data(contentsOf: url)
            #expect(preserved == bytes)
        }
    }
}

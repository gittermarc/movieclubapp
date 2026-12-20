#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

struct CollectionExportJSONReaderTests {
    private typealias Reader = CollectionExportJSONReader
    private static let sample = """
    {
      "schemaVersion":1,"exportedAt":"2026-09-30T12:00:00.000Z","timeZone":"UTC",
      "selection":{"movies":"watched","ratings":"all","backlogRatings":false,
                   "reviewerNames":true,"comments":false,"locations":false},
      "films":[{"filmKey":"F000001","list":"watched","title":"Echo","year":"1998",
                "tmdbId":1,"watchedDate":null,"watchedDay":null,"watchedLocation":null,
                "addedAt":null,"genres":[],"directors":null,"cast":["A"],
                "ratings":[{"ratingKey":"R000001","profileKey":null,"reviewerName":"",
                            "updatedAt":null,"fazitScore":1,"comment":null,
                            "scores":{"action":0,"suspense":null,"emotion":null,"humor":null,
                                      "music":null,"ambition":null,"erotic":null}}]}]
    }
    """

    @Test func acceptsHandwrittenJSONAndSeparatesZeroEmptyAndNull() throws {
        let document = try Reader.read(Data(Self.sample.utf8))
        #expect(document.selection.reviewerNames)
        #expect(!document.selection.comments)
        let film = try #require(document.films.first)
        #expect(film.genres?.isEmpty == true)
        #expect(film.directors == nil)
        let row = try #require(film.ratings.first)
        #expect(row.reviewerName == "")
        #expect(row.comment == nil)
        #expect(row.fazitScore == 1)
        #expect(row.scores.action == 0)
        #expect(row.scores.music == nil)
    }

    @Test func rejectsBooleanNumberSubstitutionsInBothDirections() throws {
        try reject(#""schemaVersion":1"#, replacingWith: #""schemaVersion":true"#)
        try reject(#""reviewerNames":true"#, replacingWith: #""reviewerNames":1"#)
        try reject(#""comments":false"#, replacingWith: #""comments":0"#)
        try reject(#""fazitScore":1"#, replacingWith: #""fazitScore":true"#)
        try reject(#""action":0"#, replacingWith: #""action":false"#)
        try reject(#""action":0"#, replacingWith: #""action":0.5"#)
    }

    @Test func rejectsUnexpectedOrMissingFieldsAndWrongShapes() throws {
        try reject(#""schemaVersion":1"#, replacingWith: #""schemaVersion":1,"review":{}"#)
        try reject(#""locations":false"#, replacingWith: #""locations":false,"access":true"#)
        try reject(#""watchedDate":null,"#, replacingWith: "")
        try reject(#""comment":null"#, replacingWith: #""comment":null,"reviewerId":null"#)
        try reject(#""music":null,"#, replacingWith: "")
        try reject(#""genres":[]"#, replacingWith: #""genres":[1]"#)
        try reject(#""year":"1998""#, replacingWith: #""year":1998"#)
        try reject("00.000Z", replacingWith: "00.00Z")
        try reject(#""tmdbId":1"#, replacingWith: #""tmdbId":0"#)
        let bom = Data([0xEF, 0xBB, 0xBF]) + Data(Self.sample.utf8)
        #expect(throws: (any Error).self) { _ = try Reader.read(bom) }
        let extra = Data((Self.sample + "{}").utf8)
        #expect(throws: (any Error).self) { _ = try Reader.read(extra) }
    }

    private func reject(_ source: String, replacingWith replacement: String) throws {
        let changed = Self.sample.replacingOccurrences(of: source, with: replacement)
        try #require(changed != Self.sample)
        #expect(throws: (any Error).self) { _ = try Reader.read(Data(changed.utf8)) }
    }
}
#endif

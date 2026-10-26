import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollOpaqueTests {
    @Test func unknownKindAndNestedMovieSourceFieldsRemainOpaqueAndMutationProtected() throws {
        let poll = try FilmPollModelSupport.poll(source: .init(presetID: UUID(), name: "Gespeichert"))
        let original = try #require(poll.payload.cloudString)
        for variant in ["kind", "movie", "source", "version"] {
            let json = try JSONSerialization.jsonObject(with: Data(original.utf8))
            var object = try #require(json as? [String: Any])
            switch variant {
            case "kind": object["kind"] = "futureFilm"
            case "version": object["schemaVersion"] = 2
            case "movie":
                var options = try #require(object["options"] as? [[String: Any]])
                var ref = try #require(options[0]["movieRef"] as? [String: Any])
                ref["futureCut"] = "Original"
                options[0]["movieRef"] = ref
                object["options"] = options
            default:
                var source = try #require(object["source"] as? [String: Any])
                source["futureMeaning"] = true
                object["source"] = source
            }
            let raw = String(decoding: try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]), as: UTF8.self)
            let unknown = MovieNightPoll(id: poll.id, groupId: poll.groupId, creatorID: poll.creatorID,
                title: poll.title, note: poll.note, createdAt: poll.createdAt, updatedAt: poll.updatedAt,
                payload: .init(cloudString: raw), statusPayload: poll.statusPayload,
                resultEventID: poll.resultEventID, revision: poll.revision)
            let copy = try JSONDecoder().decode(MovieNightPoll.self, from: JSONEncoder().encode(unknown))
            #expect(copy.payload.cloudString == raw)
            #expect(copy.issue != nil)
            #expect(throws: MovieNightPollError.self) { _ = try copy.dateContent() }
            #expect(throws: MovieNightPollError.self) { _ = try MovieNightPollCommand.cancel(baseline: copy) }
        }
    }
}

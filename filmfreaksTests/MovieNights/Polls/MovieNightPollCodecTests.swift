import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollCodecTests {
    @Test func canonicalFractionalDatesAreStableForSameCommandAndBaselineRetries() throws {
        let fractional = Date(timeIntervalSince1970: 1_800_000_000.1234567)
        let command = try MovieNightPollCommand.createDatePoll(groupID: "fractional", creatorID: PollTestSupport.creator,
            title: "Termin", options: [.init(utcMinute: 30_000_060), .init(utcMinute: 30_000_061)],
            planningTimeZoneID: "Europe/Berlin", now: fractional)
        let first = try command.canonicalized()
        let second = try first.canonicalized()
        let originalRetry = try command.canonicalized()
        #expect(first == second)
        #expect(first == originalRetry)
        guard case .create(let poll) = first.mutation else { Issue.record("Expected poll"); return }
        let edit = try MovieNightPollCommand.updateInformation(baseline: poll, title: "Info", note: nil, now: fractional)
        let canonicalEdit = try edit.canonicalized()
        guard case .update(let baseline, _) = canonicalEdit.mutation else { Issue.record("Expected update"); return }
        #expect(baseline == poll)
        #expect(try canonicalEdit.canonicalized() == canonicalEdit)
    }

    @Test func malformedFutureAndUnknownContentRemainExactAndNonEditable() throws {
        let poll = try PollTestSupport.poll()
        for raw in ["broken JSON", "{\"schemaVersion\":99,\"kind\":\"film\",\"future\":9007199254740993}",
                    "{\"schemaVersion\":1,\"kind\":\"film\",\"future\":true}"] {
            let future = MovieNightPoll(schemaVersion: poll.schemaVersion, id: poll.id, groupId: poll.groupId,
                creatorID: poll.creatorID, title: poll.title, note: poll.note, createdAt: poll.createdAt,
                updatedAt: poll.updatedAt, payload: .init(cloudString: raw), statusPayload: poll.statusPayload,
                resultEventID: poll.resultEventID, revision: poll.revision)
            let encoder = JSONEncoder(); let decoder = JSONDecoder()
            let decoded = try decoder.decode(MovieNightPoll.self, from: encoder.encode(future))
            #expect(decoded.payload.cloudString == raw)
            #expect(decoded.issue != nil)
            #expect(throws: (any Error).self) {
                _ = try MovieNightPollCommand.updateInformation(baseline: decoded, title: "Changed", note: nil)
            }
        }
        var unknownStatus = poll
        unknownStatus.statusPayload = .init(cloudString: "{\"schemaVersion\":2,\"status\":\"selected\",\"event\":\"future\"}")
        let copy = try JSONDecoder().decode(MovieNightPoll.self, from: JSONEncoder().encode(unknownStatus))
        #expect(copy.statusPayload == unknownStatus.statusPayload)
        #expect(throws: (any Error).self) { _ = try MovieNightPollCommand.cancel(baseline: copy) }
    }

    @Test func wrongPayloadJSONTypesAndUnknownOuterFieldsSurviveWithoutBecomingDefaults() throws {
        var poll = try PollTestSupport.poll()
        poll.statusPayload = .init(quarantinedJSON: .object(["future": .array([.null, .number(123)])]))
        poll.extraFields = ["futureEnvelope": .object(["retained": .bool(true)])]
        let data = try JSONEncoder().encode(poll)
        let copy = try JSONDecoder().decode(MovieNightPoll.self, from: data)
        #expect(copy == poll)
        #expect(copy.statusPayload.cloudString == nil)
        #expect(copy.issue != nil)
        var ballot = try PollTestSupport.ballot(poll: PollTestSupport.poll(), memberID: PollTestSupport.member)
        ballot.extraFields = ["newOuterKey": .string("retain")]
        ballot.payload = .init(cloudString: "{\"schemaVersion\":700,\"votes\":[1,2]}")
        let ballotCopy = try JSONDecoder().decode(MovieNightPollBallot.self, from: JSONEncoder().encode(ballot))
        #expect(ballotCopy == ballot)
    }

    @Test func unknownNestedOptionAndAnswerKeysArePreservedAndBlocked() throws {
        let poll = try PollTestSupport.poll()
        let payload = try #require(poll.payload.cloudString)
        let payloadJSON = try JSONSerialization.jsonObject(with: Data(payload.utf8))
        var object = try #require(payloadJSON as? [String: Any])
        var options = try #require(object["options"] as? [[String: Any]])
        options[0]["futureMeaning"] = "preserve"
        object["options"] = options
        let raw = String(decoding: try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]), as: UTF8.self)
        let future = MovieNightPoll(id: poll.id, groupId: poll.groupId, creatorID: poll.creatorID, title: poll.title,
            note: poll.note, createdAt: poll.createdAt, updatedAt: poll.updatedAt,
            payload: .init(cloudString: raw), statusPayload: poll.statusPayload,
            resultEventID: poll.resultEventID, revision: poll.revision)
        #expect(future.payload.cloudString == raw)
        #expect(throws: (any Error).self) { _ = try future.dateContent() }
        var ballot = try PollTestSupport.ballot(poll: poll, memberID: PollTestSupport.member)
        let ballotString = try #require(ballot.payload.cloudString)
        let ballotJSON = try JSONSerialization.jsonObject(with: Data(ballotString.utf8))
        var ballotObject = try #require(ballotJSON as? [String: Any])
        var answers = try #require(ballotObject["answers"] as? [[String: Any]])
        answers[0]["futureMeaning"] = true
        ballotObject["answers"] = answers
        let ballotRaw = String(decoding: try JSONSerialization.data(withJSONObject: ballotObject), as: UTF8.self)
        ballot.payload = .init(cloudString: ballotRaw)
        #expect(throws: (any Error).self) { _ = try ballot.dateContent(for: poll) }
        #expect(ballot.payload.cloudString == ballotRaw)
    }

    @Test func deterministicCloudIdentitySeparatesGroupsPollsMembersAndDelimiterText() {
        let poll = UUID(); let member = UUID()
        let groups = ["A", "A.B", "A|B", "ä/Gruppe", "A_B", "A-B"]
        var recordIDs: Set<String> = []
        for group in groups {
            let pollID = MovieNightPollIdentity.pollRecordName(groupID: group, pollID: poll)
            let ballotID = MovieNightPollIdentity.ballotRecordName(groupID: group, pollID: poll, memberID: member)
            #expect(MovieNightPollIdentity.parsePollRecordName(pollID)?.groupID == group)
            #expect(MovieNightPollIdentity.parseBallotRecordName(ballotID)?.memberID == member)
            #expect(MovieNightPollIdentity.parseBallotRecordName(ballotID)?.groupID == group)
            recordIDs.insert(pollID); recordIDs.insert(ballotID)
        }
        #expect(recordIDs.count == groups.count * 2)
        #expect(MovieNightPollIdentity.parsePollRecordName("mnp1.bad." + poll.uuidString)?.groupID == nil)
        #expect(MovieNightPollIdentity.parseBallotRecordName("mnb1.extra")?.groupID == nil)
    }
}

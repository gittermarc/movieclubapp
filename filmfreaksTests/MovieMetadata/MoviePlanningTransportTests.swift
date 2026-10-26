import Foundation
import Testing
@testable import filmfreaks

struct MoviePlanningTransportTests {
    @Test func factsURLHasNoBroadProfileAttachments() throws {
        let url = try TMDbAPI.planningFactsURL(movieID: 42, apiKey: "local-test-key")
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        #expect(components.path == "/3/movie/42")
        #expect(Set((components.queryItems ?? []).map(\.name)) == ["api_key", "language"])
        #expect(!url.absoluteString.contains("append_to_response"))
        #expect(!url.absoluteString.contains("credits"))
        #expect(!url.absoluteString.contains("recommendations"))
        #expect(!url.absoluteString.contains("collection"))
    }

    @Test func missingAPIKeyFailsBeforeARequestCanStart() throws {
        do {
            _ = try TMDbAPI.planningFactsURL(movieID: 42, apiKey: "")
            Issue.record("Missing API key was accepted")
        } catch TMDbError.missingAPIKey { }
    }

    @Test func rateLimitRetainsRetryAfterSecondsAndHTTPDate() throws {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        #expect(TMDbAPI.planningRetryAfter("12", now: now) == 12)
        #expect(TMDbAPI.planningRetryAfter("Fri, 15 Jan 2027 08:00:30 GMT", now: now) == 30)
        let response = try #require(HTTPURLResponse(url: URL(string: "https://example.com")!,
            statusCode: 429, httpVersion: nil, headerFields: ["Retry-After": "25"]))
        do {
            try TMDbAPI.validatePlanningHTTPResponse(response, now: now)
            Issue.record("429 was treated as success")
        } catch MoviePlanningTransportError.rateLimited(let delay) {
            #expect(delay == 25)
        }
    }
}

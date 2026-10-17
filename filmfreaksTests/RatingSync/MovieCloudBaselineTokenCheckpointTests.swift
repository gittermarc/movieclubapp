import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieCloudBaselineTokenCheckpointTests {
    @Test func fetchedTokensRemainUncommittedUntilDurableCheckpoint() {
        var checkpoint = MovieCloudBaselineTokenCheckpoint()
        var commits = 0
        checkpoint.append(groupId: "a") { commits += 1 }
        checkpoint.append(groupId: "a") { commits += 1 }
        #expect(commits == 0)
        checkpoint.commit(groupId: "a")
        #expect(commits == 2)
    }

    @Test func failedOrDiscardedRefreshCannotAdvanceItsTokens() {
        var checkpoint = MovieCloudBaselineTokenCheckpoint()
        var commits = 0
        checkpoint.append(groupId: "a") { commits += 1 }
        checkpoint.discard(groupId: "a")
        checkpoint.commit(groupId: "a")
        #expect(commits == 0)
    }

    @Test func tokensAreCommittedOnceAndOnlyForTheirOriginalGroup() {
        var checkpoint = MovieCloudBaselineTokenCheckpoint()
        var a = 0
        var b = 0
        checkpoint.append(groupId: "a") { a += 1 }
        checkpoint.append(groupId: "b") { b += 1 }
        checkpoint.commit(groupId: "a")
        checkpoint.commit(groupId: "a")
        #expect(a == 1)
        #expect(b == 0)
        checkpoint.commit(groupId: "b")
        #expect(b == 1)
    }

    @Test func defaultContextNormalizesBlankAndMissingGroups() {
        var checkpoint = MovieCloudBaselineTokenCheckpoint()
        var commits = 0
        checkpoint.append(groupId: nil) { commits += 1 }
        checkpoint.commit(groupId: " ")
        #expect(commits == 1)
    }
}

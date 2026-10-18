import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct DataSafetyLiveServiceGuardTests {
    @Test func hostedTestsRejectEveryGroupReadBeforeCreatingACloudKitContainer() async {
        var containerRequests = 0
        let reader = CloudKitGroupDiscoveryReader(container: {
            containerRequests += 1
            preconditionFailure("Ein isolierter Test darf keinen Live-CloudKit-Container erzeugen.")
        })
        let groupID = UUID().uuidString
        let zone = GroupDiscoveryZone(zoneName: "group.\(groupID)", ownerName: "synthetic-owner")

        await #expect(throws: DataSafetyIsolationError.self) { try await reader.accountStatus() }
        await #expect(throws: DataSafetyIsolationError.self) { try await reader.zones(in: .private) }
        await #expect(throws: DataSafetyIsolationError.self) { try await reader.zones(in: .shared) }
        await #expect(throws: DataSafetyIsolationError.self) { try await reader.root(in: zone, scope: .private) }
        await #expect(throws: DataSafetyIsolationError.self) { try await reader.root(in: zone, scope: .shared) }
        #expect(containerRequests == 0)
    }

    @Test func hostedTestsRejectTMDbRequestsBeforeURLSession() async throws {
        // An unsupported URL scheme also prevents network activity if this guard regresses.
        let url = try #require(URL(string: "tmc-isolation-test://never-request"))
        await #expect(throws: DataSafetyIsolationError.self) {
            try await TMDbAPI.shared.requestData(from: url)
        }
    }
}

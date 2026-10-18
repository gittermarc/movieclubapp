import XCTest
@testable import filmfreaks

final class DataSafetyHostedXCTestTests: XCTestCase {
    @MainActor
    func testHostWasIsolatedBeforeConstructingTheApplication() {
        let snapshot = DataSafetyRuntime.prepareForAppBootstrap()
        XCTAssertNotEqual(snapshot.launchDecision.mode, .application)
        XCTAssertNotEqual(snapshot.effectiveDecision.mode, .application)
        XCTAssertFalse(snapshot.allowsLiveServices)
        XCTAssertTrue(DataSafetyRuntime.requiresIsolation)
        XCTAssertNil(FilmfreaksAppState().live)
        XCTAssertNil(FilmfreaksLiveAppEnvironment())
    }
}

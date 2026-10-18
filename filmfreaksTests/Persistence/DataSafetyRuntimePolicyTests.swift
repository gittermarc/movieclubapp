import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct DataSafetyRuntimePolicyTests {
    private let processID = "synthetic-runtime-process"

    @Test func passiveTestFrameworkLoadingCannotChangeApplicationServicesOrStorage() {
        let initial = DataSafetyRuntimeEvidence(environment: [:], arguments: ["filmfreaks"])
        let policy = DataSafetyRuntimePolicy(initialEvidence: initial, processID: processID)
        let before = policy.snapshot(considering: initial)
        let after = policy.snapshot(considering: DataSafetyRuntimeEvidence(
            environment: ["XCInjectBundleInto": "/synthetic/filmfreaks.app/filmfreaks"],
            arguments: ["filmfreaks"], hasLoadedTestFramework: true,
            loadedBundles: [DataSafetyLoadedBundleEvidence(
                bundleURL: URL(fileURLWithPath: "/synthetic/XCTest.framework"),
                executableURL: URL(fileURLWithPath: "/synthetic/XCTest.framework/XCTest"),
                isLoaded: true, packageType: "FMWK", executableName: "XCTest"
            )]
        ))

        #expect(before == after)
        #expect(after.launchDecision.mode == .application)
        #expect(after.effectiveDecision.mode == .application)
        #expect(after.storageScope == .application)
        #expect(after.defaultsSuiteName == nil)
        #expect(after.allowsLiveServices)
        #expect(!after.requiresIsolation)
    }

    @Test func repeatedPassiveEvidenceProducesTheSameDecisionAndPersistenceScope() {
        let evidence = DataSafetyRuntimeEvidence(
            environment: ["SWIFT_TESTING_ENABLED": "0", "XCODE_RUNNING_FOR_PREVIEWS": "0"],
            arguments: ["filmfreaks"], hasLoadedTestFramework: true
        )
        let policy = DataSafetyRuntimePolicy(initialEvidence: evidence, processID: processID)
        let first = policy.snapshot(considering: evidence)
        for _ in 0..<8 {
            #expect(policy.snapshot(considering: evidence) == first)
        }
        #expect(first.allowsLiveServices)
        #expect(first.storageScope == .application)
    }

    @Test func aLateConfirmedTestFailsClosedAndCannotBeUnlatched() {
        let ordinary = DataSafetyRuntimeEvidence(environment: [:], arguments: ["filmfreaks"])
        let activeTest = DataSafetyRuntimeEvidence(
            environment: ["XCTestConfigurationFilePath": "/synthetic/Tests.xctestconfiguration"],
            arguments: ["filmfreaks"]
        )
        let policy = DataSafetyRuntimePolicy(initialEvidence: ordinary, processID: processID)
        let blocked = policy.snapshot(considering: activeTest)
        #expect(blocked.launchDecision.mode == .application)
        #expect(blocked.effectiveDecision.reason == .xctestConfiguration)
        #expect(blocked.requiresIsolation)
        #expect(!blocked.allowsLiveServices)
        #expect(blocked.storageScope == .isolatedProcess)
        #expect(blocked.defaultsSuiteName == "filmfreaks.isolated.process.\(processID)")
        #expect(policy.snapshot(considering: ordinary) == blocked)
    }

    @Test func earlyHostedTestEvidenceBlocksLiveCreationWithoutWaitingForLoadedClasses() {
        let launch = DataSafetyRuntimeEvidence(
            environment: ["XCTestConfigurationFilePath": "/synthetic/Tests.xctestconfiguration"],
            arguments: ["filmfreaks"], hasLoadedTestFramework: false, loadedBundles: []
        )
        let policy = DataSafetyRuntimePolicy(initialEvidence: launch, processID: processID)
        let snapshot = policy.snapshot(considering: launch)
        #expect(!snapshot.allowsLiveServices)
        #expect(snapshot.launchDecision.reason == .xctestConfiguration)
        #expect(snapshot.effectiveDecision == snapshot.launchDecision)
        #expect(snapshot.storageScope == .isolatedProcess)
    }

    @Test func lateExecutableTestBundleAlsoLatchesIsolation() {
        let ordinary = DataSafetyRuntimeEvidence(environment: [:], arguments: ["filmfreaks"])
        let policy = DataSafetyRuntimePolicy(initialEvidence: ordinary, processID: processID)
        let bundle = DataSafetyLoadedBundleEvidence(
            bundleURL: URL(fileURLWithPath: "/synthetic/filmfreaksTests.xctest"),
            executableURL: URL(fileURLWithPath: "/synthetic/filmfreaksTests.xctest/filmfreaksTests"),
            isLoaded: true, packageType: "BNDL", executableName: "filmfreaksTests"
        )
        let blocked = policy.snapshot(considering: DataSafetyRuntimeEvidence(
            environment: [:], arguments: ["filmfreaks"], loadedBundles: [bundle]
        ))
        #expect(blocked.effectiveDecision.reason == .loadedTestBundle)
        #expect(!blocked.allowsLiveServices)
        #expect(policy.snapshot(considering: ordinary) == blocked)
    }

    @Test func shellAndRatingFixturesRetainTheirOwnSessionMapping() {
        let session = "3A1859ED-796E-49EE-A805-2030B3605200"
        let cases: [(String, String, String)] = [
            ("-app-shell-ui-test", "TMC_APP_SHELL_UI_SESSION_ID", "filmfreaks.app-shell-ui-test."),
            ("-rating-draft-ui-test", "TMC_RATING_DRAFT_UI_SESSION_ID", "filmfreaks.rating-draft-ui-test.")
        ]
        for (argument, environmentKey, prefix) in cases {
            let launch = DataSafetyRuntimeEvidence(
                environment: [environmentKey: session], arguments: ["filmfreaks", argument]
            )
            let policy = DataSafetyRuntimePolicy(initialEvidence: launch, processID: processID)
            let initial = policy.snapshot(considering: launch)
            let later = policy.snapshot(considering: DataSafetyRuntimeEvidence(
                environment: [:], arguments: ["filmfreaks"], hasLoadedTestFramework: true
            ))
            #expect(initial == later)
            #expect(initial.defaultsSuiteName == prefix + session.lowercased())
            #expect(initial.requiresIsolation)
            #expect(!initial.allowsLiveServices)
        }
    }

    @Test func previewIsolationCannotBeReleasedByAChangedEnvironmentSnapshot() {
        let launch = DataSafetyRuntimeEvidence(
            environment: ["XCODE_RUNNING_FOR_PREVIEWS": "1"], arguments: ["filmfreaks"]
        )
        let policy = DataSafetyRuntimePolicy(initialEvidence: launch, processID: processID)
        let first = policy.snapshot(considering: launch)
        let later = policy.snapshot(considering: DataSafetyRuntimeEvidence(
            environment: ["XCODE_RUNNING_FOR_PREVIEWS": "0"], arguments: ["filmfreaks"]
        ))
        #expect(first == later)
        #expect(first.launchDecision.mode == .preview)
        #expect(!first.allowsLiveServices)
        #expect(first.defaultsSuiteName == "filmfreaks.isolated.process.\(processID)")
    }
}

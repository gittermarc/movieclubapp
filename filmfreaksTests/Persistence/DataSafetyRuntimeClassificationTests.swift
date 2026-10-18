import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct DataSafetyRuntimeClassificationTests {
    @Test func ordinaryAppLaunchDoesNotRequireIsolation() {
        let decision = DataSafetyRuntimeClassifier.decide(DataSafetyRuntimeEvidence(
            environment: [:],
            arguments: ["filmfreaks", "-AppleLanguages", "(de)", "-NSDocumentRevisionsDebugMode", "YES"]
        ))
        #expect(decision.mode == .application)
        #expect(decision.reason == .normalApplication)
    }

    @Test func anAvailableTestClassOrDevelopmentFrameworkIsNotAnActiveTest() {
        let evidence = DataSafetyRuntimeEvidence(
            environment: ["XCInjectBundleInto": "/synthetic/filmfreaks.app/filmfreaks"],
            arguments: ["/synthetic/filmfreaks.app/filmfreaks"],
            hasLoadedTestFramework: true,
            loadedBundles: [DataSafetyLoadedBundleEvidence(
                bundleURL: URL(fileURLWithPath: "/synthetic/XCTest.framework"),
                executableURL: URL(fileURLWithPath: "/synthetic/XCTest.framework/XCTest"),
                isLoaded: true, packageType: "FMWK", executableName: "XCTest"
            )]
        )
        #expect(DataSafetyRuntimeClassifier.decide(evidence).mode == .application)
    }

    @Test func explicitFixturesAndHostedLaunchMarkersAreRecognizedBeforeBundleLoading() {
        let environments: [[String: String]] = [
            ["XCTestConfigurationFilePath": "/synthetic/Tests.xctestconfiguration"],
            ["XCTestSessionIdentifier": "3A1859ED-796E-49EE-A805-2030B3605200"],
            ["XCTestBundlePath": "/synthetic/filmfreaksTests.xctest"],
            ["XCInjectBundle": "/synthetic/filmfreaksTests.xctest"],
            ["SWIFT_TESTING_ENABLED": "1"],
            ["SWIFT_TESTING_TEST_BUNDLE_PATH": "/synthetic/filmfreaksTests.xctest"],
            ["TMC_ISOLATED_TEST_HOST": "1"],
            ["XCODE_RUNNING_FOR_PREVIEWS": "1"]
        ]
        for environment in environments {
            let decision = DataSafetyRuntimeClassifier.decide(DataSafetyRuntimeEvidence(
                environment: environment, arguments: ["filmfreaks"],
                hasLoadedTestFramework: false, loadedBundles: []
            ))
            #expect(decision.mode != .application)
            #expect(decision.reason != .normalApplication)
        }
        for argument in ["-app-shell-ui-test", "-rating-draft-ui-test", "-tmc-isolated-test-host"] {
            let decision = DataSafetyRuntimeClassifier.decide(DataSafetyRuntimeEvidence(
                environment: [:], arguments: ["filmfreaks", argument]
            ))
            #expect(decision.mode == .testing)
        }
    }

    @Test func booleanMarkersRequireAnEnabledValue() {
        for key in ["SWIFT_TESTING_ENABLED", "TMC_ISOLATED_TEST_HOST", "XCODE_RUNNING_FOR_PREVIEWS"] {
            for value in ["1", "true", "TRUE", "yes", "YES", "on", " true "] {
                let decision = DataSafetyRuntimeClassifier.decide(DataSafetyRuntimeEvidence(
                    environment: [key: value], arguments: ["filmfreaks"]
                ))
                #expect(decision.mode != .application)
            }
            for value in ["", " ", "0", "false", "FALSE", "no", "NO", "off", "disabled"] {
                let decision = DataSafetyRuntimeClassifier.decide(DataSafetyRuntimeEvidence(
                    environment: [key: value], arguments: ["filmfreaks"]
                ))
                #expect(decision.mode == .application)
            }
        }
    }

    @Test func emptyMarkersAndSimilarNamesDoNotProveAnActiveTest() {
        let emptyMarkers = Dictionary(uniqueKeysWithValues: [
            "XCTestConfigurationFilePath", "XCTestSessionIdentifier", "XCTestBundlePath",
            "SWIFT_TESTING_TEST_BUNDLE_PATH", "XCInjectBundle", "XCInjectBundleInto"
        ].map { ($0, " ") })
        #expect(DataSafetyRuntimeClassifier.decide(DataSafetyRuntimeEvidence(
            environment: emptyMarkers, arguments: ["filmfreaks"]
        )).mode == .application)

        let similarNames = DataSafetyRuntimeEvidence(
            environment: [
                "XCTestConfigurationFilePath": "/synthetic/Tests.xctestconfiguration.backup",
                "XCTestBundlePath": "/synthetic/Tests.xctest.backup",
                "SWIFT_TESTING_TEST_BUNDLE_PATH": "/synthetic/Tests.xctest-cache"
            ],
            arguments: ["/synthetic/xctest-helper", "--file=/synthetic/Tests.xctest", "/synthetic/xctest-data/cache"]
        )
        #expect(DataSafetyRuntimeClassifier.decide(similarNames).mode == .application)
    }

    @Test func absentEmptyAndDisabledPathMarkersDoNotCreateATestHost() {
        let markerKeys = [
            "XCTestConfigurationFilePath", "XCTestSessionIdentifier", "XCTestBundlePath",
            "SWIFT_TESTING_TEST_BUNDLE_PATH", "XCInjectBundle", "XCInjectBundleInto", "DYLD_INSERT_LIBRARIES"
        ]
        for key in markerKeys {
            for value in ["", " ", "0", "false"] {
                #expect(DataSafetyRuntimeClassifier.decide(DataSafetyRuntimeEvidence(
                    environment: [key: value], arguments: ["filmfreaks"]
                )).mode == .application)
            }
        }
        #expect(DataSafetyRuntimeClassifier.decide(DataSafetyRuntimeEvidence(
            environment: [:], arguments: ["filmfreaks"]
        )).mode == .application)
    }

    @Test func runnerAndInjectionMarkersRequireTheActualExecutableName() {
        let runner = DataSafetyRuntimeClassifier.decide(DataSafetyRuntimeEvidence(
            environment: [:], arguments: ["/synthetic/usr/bin/xctest", "/synthetic/Tests.xctest"]
        ))
        #expect(runner.reason == .xctestRunner)
        let injection = DataSafetyRuntimeClassifier.decide(DataSafetyRuntimeEvidence(
            environment: ["DYLD_INSERT_LIBRARIES": "/synthetic/other.dylib:/synthetic/libXCTestBundleInject.dylib"],
            arguments: ["filmfreaks"]
        ))
        #expect(injection.reason == .xctestInjection)
        for path in ["/synthetic/libXCTestBundleInject.dylib.backup", "/synthetic/MyXCTestBundleInjectHelper.dylib"] {
            #expect(DataSafetyRuntimeClassifier.decide(DataSafetyRuntimeEvidence(
                environment: ["DYLD_INSERT_LIBRARIES": path], arguments: ["filmfreaks"]
            )).mode == .application)
        }
        #expect(DataSafetyRuntimeClassifier.decide(DataSafetyRuntimeEvidence(
            environment: [:], arguments: ["filmfreaks", "/synthetic/usr/bin/xctest", "/synthetic/Tests.xctest"]
        )).mode == .application)
        #expect(DataSafetyRuntimeClassifier.decide(DataSafetyRuntimeEvidence(
            environment: [:], arguments: ["/synthetic/usr/bin/xctest"]
        )).mode == .application)
    }

    @Test func invalidSessionAndRelativeBundlePathsDoNotProveTestExecution() {
        let decision = DataSafetyRuntimeClassifier.decide(DataSafetyRuntimeEvidence(
            environment: [
                "XCTestSessionIdentifier": "not-a-session",
                "XCTestConfigurationFilePath": "Tests.xctestconfiguration",
                "XCTestBundlePath": "Tests.xctest",
                "SWIFT_TESTING_TEST_BUNDLE_PATH": "Tests.xctest",
                "XCInjectBundle": "Tests.xctest"
            ], arguments: ["filmfreaks"]
        ))
        #expect(decision.mode == .application)
    }

    @Test func swiftTestingAcceptsCanonicalTestBundleExecutablePaths() {
        for path in [
            "/synthetic/filmfreaksTests.xctest/filmfreaksTests",
            "/synthetic/filmfreaksTests.xctest/Contents/MacOS/filmfreaksTests"
        ] {
            let decision = DataSafetyRuntimeClassifier.decide(DataSafetyRuntimeEvidence(
                environment: ["SWIFT_TESTING_TEST_BUNDLE_PATH": path], arguments: ["filmfreaks"]
            ))
            #expect(decision.reason == .swiftTestingBundle)
        }
        for path in [
            "/synthetic/filmfreaksTests.xctest/AnotherExecutable",
            "/synthetic/filmfreaksTests.xctest/Resources/filmfreaksTests"
        ] {
            #expect(DataSafetyRuntimeClassifier.decide(DataSafetyRuntimeEvidence(
                environment: ["SWIFT_TESTING_TEST_BUNDLE_PATH": path], arguments: ["filmfreaks"]
            )).mode == .application)
        }
    }

    @Test func diagnosticReasonDoesNotExposeLaunchValues() {
        let secretPath = "/synthetic/private-marker/Tests.xctestconfiguration"
        let decision = DataSafetyRuntimeClassifier.decide(DataSafetyRuntimeEvidence(
            environment: ["XCTestConfigurationFilePath": secretPath, "EXAMPLE_SECRET": "never-display-this"],
            arguments: ["filmfreaks"]
        ))
        #expect(decision.diagnosticDescription.contains("test.xctest.configuration"))
        #expect(!decision.diagnosticDescription.contains(secretPath))
        #expect(!decision.diagnosticDescription.contains("never-display-this"))
    }

}

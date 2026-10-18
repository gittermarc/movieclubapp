import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct DataSafetyLoadedTestBundleTests {
    @Test func executableTestBundlesRequireLoadedAndMatchingBundleMetadata() {
        let genuine = bundleEvidence()
        #expect(classify(genuine).reason == .loadedTestBundle)
        #expect(classify(bundleEvidence(isLoaded: false)).mode == .application)
        #expect(classify(bundleEvidence(packageType: "FMWK")).mode == .application)
        #expect(classify(bundleEvidence(packageType: nil)).mode == .application)
        #expect(classify(bundleEvidence(executableName: nil)).mode == .application)
        #expect(classify(bundleEvidence(executableURL: nil)).mode == .application)
        #expect(classify(bundleEvidence(executableName: "AnotherExecutable")).mode == .application)
        #expect(classify(bundleEvidence(executableName: "../filmfreaksTests")).mode == .application)
        #expect(classify(bundleEvidence(executableURL: "/synthetic/Other.bundle/filmfreaksTests")).mode == .application)
        #expect(classify(bundleEvidence(bundleURL: "/synthetic/filmfreaksTests.xctest.backup")).mode == .application)
        #expect(classify(bundleEvidence(bundleURL: "/synthetic/filmfreaksTests.framework")).mode == .application)
    }

    @Test func macOSStyleLoadedTestBundleIsRecognized() {
        let bundle = bundleEvidence(
            executableURL: "/synthetic/filmfreaksTests.xctest/Contents/MacOS/filmfreaksTests"
        )
        #expect(classify(bundle).reason == .loadedTestBundle)
    }

    @Test func remoteURLsCannotProveALoadedLocalTestBundle() throws {
        let bundle = DataSafetyLoadedBundleEvidence(
            bundleURL: try #require(URL(string: "https://example.invalid/Tests.xctest")),
            executableURL: try #require(URL(string: "https://example.invalid/Tests.xctest/Tests")),
            isLoaded: true, packageType: "BNDL", executableName: "Tests"
        )
        #expect(classify(bundle).mode == .application)
    }

    private func classify(_ bundle: DataSafetyLoadedBundleEvidence) -> DataSafetyRuntimeDecision {
        DataSafetyRuntimeClassifier.decide(DataSafetyRuntimeEvidence(
            environment: [:], arguments: ["filmfreaks"], loadedBundles: [bundle]
        ))
    }

    private func bundleEvidence(
        bundleURL: String = "/synthetic/filmfreaksTests.xctest",
        executableURL: String? = "/synthetic/filmfreaksTests.xctest/filmfreaksTests",
        isLoaded: Bool = true,
        packageType: String? = "BNDL",
        executableName: String? = "filmfreaksTests"
    ) -> DataSafetyLoadedBundleEvidence {
        DataSafetyLoadedBundleEvidence(
            bundleURL: URL(fileURLWithPath: bundleURL),
            executableURL: executableURL.map { URL(fileURLWithPath: $0) },
            isLoaded: isLoaded, packageType: packageType, executableName: executableName
        )
    }
}

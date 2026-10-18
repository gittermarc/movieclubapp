import Foundation

nonisolated enum DataSafetyRuntimeMode: String, Sendable {
    case application
    case testing
    case preview
}

/// Codes are deliberately fixed and contain no process values or filesystem paths.
nonisolated enum DataSafetyRuntimeReason: String, CaseIterable, Sendable {
    case normalApplication = "app.normal"
    case appShellFixture = "test.fixture.shell"
    case ratingDraftFixture = "test.fixture.rating"
    case explicitTestHost = "test.host.explicit"
    case previewLaunch = "preview.launch"
    case xctestConfiguration = "test.xctest.configuration"
    case xctestSession = "test.xctest.session"
    case xctestBundleLaunch = "test.xctest.bundle"
    case xctestInjection = "test.xctest.injection"
    case swiftTestingEnabled = "test.swift.enabled"
    case swiftTestingBundle = "test.swift.bundle"
    case xctestRunner = "test.xctest.runner"
    case loadedTestBundle = "test.bundle.loaded"

    var description: String {
        switch self {
        case .normalApplication: "Regulärer Appstart"
        case .appShellFixture: "Explizite Shell-Testoberfläche"
        case .ratingDraftFixture: "Explizite Bewertungs-Testoberfläche"
        case .explicitTestHost: "Expliziter isolierter Testhost"
        case .previewLaunch: "Aktiver SwiftUI-Previewstart"
        case .xctestConfiguration: "Gültige XCTest-Startkonfiguration"
        case .xctestSession: "Gültige XCTest-Sitzungskennung"
        case .xctestBundleLaunch: "Explizit angegebenes XCTest-Testbundle"
        case .xctestInjection: "Aktiver XCTest-Bundle-Injektor"
        case .swiftTestingEnabled: "Swift-Testing-Start ausdrücklich aktiviert"
        case .swiftTestingBundle: "Explizit angegebenes Swift-Testing-Testbundle"
        case .xctestRunner: "XCTest-Testprogramm als Prozesseinstieg"
        case .loadedTestBundle: "Geladenes ausführbares Testbundle"
        }
    }
}

nonisolated struct DataSafetyRuntimeDecision: Equatable, Sendable {
    let mode: DataSafetyRuntimeMode
    let reason: DataSafetyRuntimeReason

    var requiresIsolation: Bool { mode != .application }
    var allowsLiveServices: Bool { !requiresIsolation }
    var diagnosticDescription: String { "\(reason.description) [\(reason.rawValue)]" }
}

nonisolated enum DataSafetyStorageScope: Equatable, Sendable {
    case application
    case isolatedProcess
    case appShellFixture(sessionID: String)
    case ratingDraftFixture(sessionID: String)
}

nonisolated struct DataSafetyUIFixtureSelection: Equatable, Sendable {
    nonisolated enum Kind: Equatable, Sendable {
        case ratingDraft
        case appShell
    }

    let kind: Kind
    let sessionID: String

    var suiteName: String {
        switch kind {
        case .ratingDraft: "filmfreaks.rating-draft-ui-test.\(sessionID)"
        case .appShell: "filmfreaks.app-shell-ui-test.\(sessionID)"
        }
    }

    init?(evidence: DataSafetyRuntimeEvidence, processID: String) {
        let sessionKey: String
        if evidence.arguments.contains("-rating-draft-ui-test") {
            kind = .ratingDraft
            sessionKey = "TMC_RATING_DRAFT_UI_SESSION_ID"
        } else if evidence.arguments.contains("-app-shell-ui-test") {
            kind = .appShell
            sessionKey = "TMC_APP_SHELL_UI_SESSION_ID"
        } else {
            return nil
        }
        sessionID = evidence.environment[sessionKey]
            .flatMap { UUID(uuidString: $0)?.uuidString.lowercased() } ?? processID
    }
}

/// This value describes ownership only. Reading it does not open defaults or files.
nonisolated struct DataSafetyRuntimeSnapshot: Equatable, Sendable {
    let launchDecision: DataSafetyRuntimeDecision
    let effectiveDecision: DataSafetyRuntimeDecision
    let storageScope: DataSafetyStorageScope
    let defaultsSuiteName: String?
    let uiFixture: DataSafetyUIFixtureSelection?

    var requiresIsolation: Bool { effectiveDecision.requiresIsolation }
    var allowsLiveServices: Bool { effectiveDecision.allowsLiveServices }
}

/// One process decision, with a one-way safety latch for subsequently proven tests.
/// Passive framework availability is deliberately not accepted as such proof.
nonisolated final class DataSafetyRuntimePolicy: @unchecked Sendable {
    private let lock = NSLock()
    private let processID: String
    private let uiFixture: DataSafetyUIFixtureSelection?
    private let launchDecision: DataSafetyRuntimeDecision
    private var effectiveDecision: DataSafetyRuntimeDecision

    init(initialEvidence: DataSafetyRuntimeEvidence, processID: String) {
        self.processID = processID
        uiFixture = DataSafetyUIFixtureSelection(evidence: initialEvidence, processID: processID)
        let decision = DataSafetyRuntimeClassifier.decide(initialEvidence)
        launchDecision = decision
        effectiveDecision = decision
    }

    func snapshot(considering evidence: DataSafetyRuntimeEvidence) -> DataSafetyRuntimeSnapshot {
        lock.lock()
        defer { lock.unlock() }
        if !effectiveDecision.requiresIsolation {
            let observed = DataSafetyRuntimeClassifier.decide(evidence)
            if observed.requiresIsolation { effectiveDecision = observed }
        }
        let scope = storageScope()
        return DataSafetyRuntimeSnapshot(
            launchDecision: launchDecision,
            effectiveDecision: effectiveDecision,
            storageScope: scope,
            defaultsSuiteName: defaultsSuiteName(for: scope),
            uiFixture: uiFixture
        )
    }

    private func storageScope() -> DataSafetyStorageScope {
        guard effectiveDecision.requiresIsolation else { return .application }
        if let uiFixture {
            switch uiFixture.kind {
            case .appShell: return .appShellFixture(sessionID: uiFixture.sessionID)
            case .ratingDraft: return .ratingDraftFixture(sessionID: uiFixture.sessionID)
            }
        }
        return .isolatedProcess
    }

    private func defaultsSuiteName(for scope: DataSafetyStorageScope) -> String? {
        switch scope {
        case .application: nil
        case .isolatedProcess: "filmfreaks.isolated.process.\(processID)"
        case .appShellFixture(let session): "filmfreaks.app-shell-ui-test.\(session)"
        case .ratingDraftFixture(let session): "filmfreaks.rating-draft-ui-test.\(session)"
        }
    }
}

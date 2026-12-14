import Darwin
import Foundation
import UIKit
import XCTest

/// A separate retained attachment for every finished matrix cell and repetition.
/// The Mac runner adds the Xcode version and its validated destination.
struct ShellPerformanceSample: Encodable {
    let schemaVersion = 1
    let dataVersion: Int
    let mode: String
    let count: Int
    let cache: String
    let optional: String
    let iteration: Int
    let sessionID: String
    let device: String
    let os: String
    let simulator: Bool
    let buildConfiguration = "Debug"
    let metrics: [String: Double]

    @MainActor
    init(configuration: ShellPerformanceCase, report: [String: Double]) throws {
        var readings = report
        guard let version = readings.removeValue(forKey: "dataVersion"), version == 1,
              readings.values.allSatisfy({ $0.isFinite && $0 >= 0 }) else {
            throw ShellMeasurementError("Unbekannte Datenversion oder ungültiger Messwert.")
        }
        dataVersion = Int(version)
        mode = configuration.mode.rawValue
        count = configuration.count
        cache = configuration.cache
        optional = configuration.failure ? "failure" : "slow"
        iteration = configuration.iteration
        sessionID = configuration.sessionID
        #if targetEnvironment(simulator)
        simulator = true
        device = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] ?? UIDevice.current.model
        #else
        simulator = false
        var system = utsname()
        guard uname(&system) == 0 else { throw ShellMeasurementError("Das Gerätemodell fehlt.") }
        device = withUnsafeBytes(of: &system.machine) { bytes in
            String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
        }
        #endif
        os = "\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)"
        metrics = readings
        try validate()
    }

    private func validate() throws {
        let timings = ["persistenceMS", "storeMS", "movieStoreMS", "releaseMS", "clubSnapshotMS",
                       "castWaitMS", "castActiveMS", "flushMS",
                       "launchToHittableMS", "statsLocalMS", "statsOptionalMS",
                       "statsOptionalActiveMS", "optionalWaitMS", "imageMS", "metadataMS",
                       "warmImageMS", "repeatedDiskMetadataMS", "scrollMS"]
        let calls: Double = cache == "empty" ? 16 : 0
        guard timings.allSatisfy({ metrics[$0] != nil }),
              metrics["watched"] == Double(count * 80 / 100),
              metrics["backlog"] == Double(count * 20 / 100),
              metrics["statsMovies"] == Double(count * 64 / 100),
              metrics["members"] == 6, metrics["optionalCalls"] == 1,
              metrics["castCalls"] == Double(count / 25),
              metrics["castUpdated"] == (optional == "failure" ? 0 : Double(count / 25)),
              (metrics["optionalPeople"] ?? 0) > 0,
              metrics["imageSourceCalls"] == calls, metrics["metadataSourceCalls"] == calls,
              metrics["imageRAMHits"] == 0, metrics["warmImageRAMHits"] == 16,
              metrics["warmImageSourceCalls"] == 0, metrics["repeatedDiskMetadataSourceCalls"] == 0,
              metrics["scrollGestures"] == 6 else {
            throw ShellMeasurementError("Unvollständige Messung für \(count), \(cache), \(optional), \(iteration).")
        }
    }

    @MainActor
    func attachment() throws -> XCTAttachment {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .prettyPrinted]
        let attachment = XCTAttachment(data: try encoder.encode(self), uniformTypeIdentifier: "public.json")
        attachment.name = "TMC-Sample-\(sessionID).json"
        attachment.lifetime = .keepAlways
        return attachment
    }
}

#if DEBUG && targetEnvironment(simulator)
import Foundation
import UIKit
import XCTest

struct DiscoveryMeasurementSample: Encodable {
    let schemaVersion = 1
    let dataVersion: Int
    let responseVersion: Int
    let mode: String
    let count: Int
    let cache: String
    let iteration: Int
    let sessionID: String
    let device: String
    let os: String
    let simulator = true
    let buildConfiguration = "Debug"
    let metrics: [String: Double]

    @MainActor
    init(item: DiscoveryMeasurementCase, cache: String, readings: [String: Double]) throws {
        var values = readings
        guard let data = values.removeValue(forKey: "dataVersion"), data == 1,
              let response = values.removeValue(forKey: "responseVersion"), response == 1
        else { throw ShellMeasurementError("Unbekannte Daten- oder Antwortversion.") }
        dataVersion = Int(data)
        responseVersion = Int(response)
        mode = item.mode
        count = item.count
        self.cache = cache
        iteration = item.iteration
        sessionID = item.sessionID
        device = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] ?? UIDevice.current.model
        os = "\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)"
        metrics = values
        try validate()
    }

    private func validate() throws {
        var counts: [String: Double] = [
            "watched": Double(count * 4 / 5), "backlog": Double(count / 5), "members": 6,
            "visible": 12, "sourceCalls": cache == "empty" ? 3 : 0,
            "diskHits": cache == "disk" ? 1 : 0, "ramHits": cache == "ram" ? 1 : 0,
            "rankRuns": cache == "ram" ? 0 : 1
        ]
        var measurements = ["openMS", "hittableMS", "windowWidth", "windowHeight"]
        if cache == "ram" {
            measurements += ["ratingChangeMS", "hideMS"]
            counts["localSourceCalls"] = 0
            counts["localRankRuns"] = 2
            counts["replenished"] = 1
        } else {
            measurements += ["profileMS", "sourceMS", "filterMS", "rankMS"]
        }
        guard metrics.count == counts.count + measurements.count,
              metrics.values.allSatisfy(\.isFinite),
              counts.allSatisfy({ metrics[$0.key] == $0.value }),
              measurements.allSatisfy({ key in metrics[key].map { $0 > 0 } == true }) else {
            throw ShellMeasurementError("Unvollständige Probe für \(count) Filme · \(cache) · \(iteration).")
        }
    }

    @MainActor
    func attachment() throws -> XCTAttachment {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .prettyPrinted]
        let attachment = XCTAttachment(data: try encoder.encode(self), uniformTypeIdentifier: "public.json")
        attachment.name = "TMC-Discovery-\(sessionID)-\(cache).json"
        attachment.lifetime = .keepAlways
        return attachment
    }
}
#endif

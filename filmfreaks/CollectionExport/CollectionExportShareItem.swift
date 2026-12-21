import Foundation
import UniformTypeIdentifiers

nonisolated extension CollectionExportPreview {
    /// v1 supplies a validated UTC instant with ASCII digits, down to milliseconds.
    var transferFilename: String {
        let digits = exportedAt.utf8.filter { $0 >= 48 && $0 <= 57 }
        guard digits.count == 17 else { return suggestedFilename }
        let day = String(decoding: digits.prefix(8), as: UTF8.self)
        let time = String(decoding: digits.dropFirst(8).prefix(6), as: UTF8.self)
        return "TMC-Sammlung-\(day)-\(time)Z." + format.fileFormat.rawValue
    }
}

/// A provider may outlive its activity. It owns no bytes and has no way to
/// switch from the runtime of the original tap to another delivery mode.
@MainActor
final class CollectionExportShareItem {
    let filename: String
    let typeIdentifier: String
    private let live: Bool
    private var fetch: (@MainActor () -> Data?)?
    private var delivered = false

    init(preview: CollectionExportPreview, live: Bool, fetch: @escaping @MainActor () -> Data?) {
        filename = preview.transferFilename
        switch preview.format {
        case .json: typeIdentifier = UTType.json.identifier
        case .csv: typeIdentifier = UTType.commaSeparatedText.identifier
        }
        self.live = live
        self.fetch = fetch
    }

    func revoke() { fetch = nil }

    func read() -> Data? {
        guard let fetch, live == DataSafetyRuntime.allowsLiveServices,
              let data = fetch(), live == DataSafetyRuntime.allowsLiveServices else {
            CollectionExportShareTrace.readDenied.record()
            return nil
        }
        CollectionExportShareTrace.readAccepted.record()
        delivered = true
        return data
    }

    /// An empty system acknowledgement must not consume the user's preview.
    func checkedResult(_ outcome: CollectionExportShareOutcome) -> CollectionExportShareOutcome {
        outcome == .finished && !delivered ? .failed : outcome
    }

    func providers(requireLive: Bool) -> [NSItemProvider] {
        let provider = NSItemProvider()
        provider.suggestedName = filename
        provider.registerDataRepresentation(forTypeIdentifier: typeIdentifier, visibility: .all) { [self] reply in
            let progress = Progress(totalUnitCount: 1)
            Task { @MainActor in
                defer { progress.completedUnitCount = 1 }
                guard !progress.isCancelled, requireLive == self.live, let data = self.read() else {
                    reply(nil, CocoaError(.userCancelled))
                    return
                }
                reply(data, nil)
            }
            return progress
        }
        return [provider]
    }
}

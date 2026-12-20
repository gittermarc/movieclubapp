import Foundation
import UniformTypeIdentifiers

/// Single, revocable byte representation. The permission is a weak link to
/// the attempt. There is no model, URL, title, preview text or activity here.
@MainActor
final class YearInReviewShareItem {
    let filename: String
    private var bytes: Data?
    private let allowed: @MainActor () -> Bool

    init(png: Data, year: Int, allowed: @escaping @MainActor () -> Bool) {
        filename = "Filmjahr-\(year).png"
        bytes = png
        self.allowed = allowed
    }

    func read() -> Data? {
        guard bytes != nil, allowed() else {
            revoke()
            return nil
        }
        return bytes
    }

    func revoke() { bytes = nil }

    /// Exactly one provider and one registered representation. No UIImage
    /// conversion, suggested captions, file URLs or alternate encodings.
    func providers(requireLive: Bool) -> [NSItemProvider] {
        let provider = NSItemProvider()
        provider.suggestedName = filename
        provider.registerDataRepresentation(forTypeIdentifier: UTType.png.identifier,
                                            visibility: .all) { [self] reply in
            Task { @MainActor in
                guard !requireLive || DataSafetyRuntime.allowsLiveServices, let data = self.read() else {
                    reply(nil, CocoaError(.userCancelled))
                    return
                }
                reply(data, nil)
            }
            return nil
        }
        return [provider]
    }
}

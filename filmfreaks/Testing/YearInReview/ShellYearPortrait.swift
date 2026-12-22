#if DEBUG && targetEnvironment(simulator)
import CoreFoundation
import CoreGraphics
import Foundation

/// Isolated sample credits. Each image is a local poster motif and a monogram,
/// so even a successful portrait lookup cannot introduce an invented face.
nonisolated enum ShellYearPortrait: Int, CaseIterable, Sendable {
    case liv = 66001, jonas = 66002, ada = 66003

    var path: String { "/tmc-credits-\(rawValue).png" }

    private var films: [ShellYearPoster] {
        switch self {
        case .liv: [.bridge, .tide, .mist]
        case .jonas: [.bridge, .harbor, .tide]
        case .ada: [.harbor, .mist]
        }
    }

    private var name: String {
        switch self {
        case .liv: "Liv Berg"
        case .jonas: "Jonas Bell"
        case .ada: "Ada Winter"
        }
    }

    @MainActor
    func belongs(to film: UUID) -> Bool {
        films.contains { AppShellUITestYearInReview.id($0.rawValue) == film }
    }

    @MainActor
    static func addCredits(to film: Movie) -> Movie {
        var copy = film
        let people = allCases.filter { $0.belongs(to: film.id) }
        let cast = people.filter { $0 != .ada }.map { CastMember(personId: $0.rawValue, name: $0.name) }
        if !cast.isEmpty { copy.cast = cast }
        if people.contains(.ada) { copy.directors = [CastMember(personId: ada.rawValue, name: ada.name)] }
        return copy
    }

    private var design: (light: Int, shade: Int, ink: Int) {
        switch self {
        case .liv: (0x78F5DB, 0x116487, 0x082238)
        case .jonas: (0xFFBD55, 0xDC3532, 0x321427)
        case .ada: (0xF9A0C2, 0x562C8D, 0x231539)
        }
    }

    @concurrent
    func render(_ target: ImagePixelSize) async throws -> PreparedImageBitmap {
        try Task.checkCancellation()
        let half = min(target.width / 2, target.height / 3)
        let space = CGColorSpaceCreateDeviceRGB()
        guard half > 0, let canvas = CGContext(
            data: nil, width: 2 * half, height: 3 * half, bitsPerComponent: 8, bytesPerRow: 0,
            space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else { throw CocoaError(.coderInvalidValue) }
        let scale = CGFloat(half) / 150
        canvas.scaleBy(x: scale, y: scale)
        let art = ShellYearPosterCanvas(canvas: canvas, ink: design.ink)
        let sky = [art.color(design.light), art.color(design.shade)] as CFArray
        guard let gradient = CGGradient(colorsSpace: space, colors: sky, locations: nil) else {
            throw CocoaError(.coderInvalidValue)
        }
        canvas.drawLinearGradient(gradient, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: 450), options: [])
        switch self {
        case .liv: art.tide()
        case .jonas: art.harbor()
        case .ada: art.mist()
        }
        art.sun(150, 225, 99, design.light)
        art.sun(150, 225, 96, design.ink)
        canvas.translateBy(x: 0, y: 168)
        let initials = String(name.split(separator: " ").compactMap(\.first))
        art.title(initials, face: "BebasNeue-Regular", tint: 0xFFF1D2)
        try Task.checkCancellation()
        guard let result = canvas.makeImage() else { throw CocoaError(.coderInvalidValue) }
        return PreparedImageBitmap(image: result)
    }
}
#endif

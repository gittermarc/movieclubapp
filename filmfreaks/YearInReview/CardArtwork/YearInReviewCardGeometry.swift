import CoreGraphics

/// Only fixed, trusted raster sizes. Neither a PNG header nor the window
/// dimensions can choose a size or increase an allocation limit.
nonisolated enum YearInReviewCardGeometry: String, CaseIterable, Sendable {
    case card
    case story

    var width: Int { 1080 }
    var height: Int { self == .card ? 1350 : 1920 }
    var aspectRatio: CGFloat { CGFloat(width) / CGFloat(height) }
    var bounds: CGRect { CGRect(x: 0, y: 0, width: CGFloat(width), height: CGFloat(height)) }
    var bytesPerRow: Int { width * 4 }
    var bitmapBytes: Int { bytesPerRow * height }
    var maxPNGBytes: Int { width * height * 5 }

    var safeArea: CGRect {
        switch self {
        case .card: CGRect(x: 86, y: 66, width: 908, height: 1172)
        case .story: CGRect(x: 86, y: 240, width: 908, height: 1420)
        }
    }

    var label: String {
        switch self {
        case .card: "Karte · 4:5"
        case .story: "Story · 9:16"
        }
    }

    func matches(_ image: CGImage) -> Bool {
        image.width == width && image.height == height
    }
}

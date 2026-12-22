#if DEBUG && targetEnvironment(simulator) && TMC_FILMJAHR_VISUAL
import CoreFoundation
internal import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers
@testable import filmfreaks

/// A separate visual recipe. Every film is admitted, including all 5,000
/// in the large case. The opening always has five different local paths.
nonisolated struct YearInReviewVisualFixture: Sendable {
    static let now = Date(timeIntervalSince1970: 1_918_555_200)
    let movies: [Movie]
    let posters: [String: Data]

    @concurrent
    static func make(size: Int, group: String) async throws -> Self {
        let motifs: [ShellYearPoster] = [.bridge, .harbor, .tide, .mist, .light]
        guard [100, 1000, 5000].contains(size),
              let target = ImagePixelSize(pixelsWide: 640, pixelsHigh: 960) else {
            throw CocoaError(.coderInvalidValue)
        }
        var posters: [String: Data] = [:]
        for motif in motifs {
            let image = try await motif.render(target)
            posters[String(motif.path.dropFirst())] = try png(image)
        }
        let days = ["01", "02", "03", "04", "05"].map {
            YearInReviewHistory.instant("2030-\($0)-12T12:00:00Z")
        }
        let person = YearInReviewHistory.a
        var rows: [Movie] = []
        rows.reserveCapacity(size)
        for index in 0..<size {
            try Task.checkCancellation()
            let month = index % days.count
            let poster = motifs[(month + index / days.count) % motifs.count]
            let rating = Rating(id: id(2, index), reviewerId: person.id, reviewerName: person.name,
                                scores: [:], comment: "", fazitScore: 1 + index % 10, updatedAt: days[month])
            var movie = Movie(id: id(1, index), title: "Kino \(index + 1)", year: "2029",
                              ratings: [rating], posterPath: poster.path, watchedDate: days[month],
                              addedAt: days[month])
            movie.groupId = group
            rows.append(movie)
        }
        return Self(movies: rows, posters: posters)
    }

    private static func id(_ kind: UInt8, _ index: Int) -> UUID {
        UUID(uuid: (0x56, 0x49, 0x53, kind, 0, 0, 0x40, 0, 0x80, 0, 0, 0, 0, 0,
                    UInt8(index >> 8), UInt8(truncatingIfNeeded: index)))
    }

    private static func png(_ bitmap: PreparedImageBitmap) throws -> Data {
        let data = NSMutableData()
        guard let output = CGImageDestinationCreateWithData(
            data as CFMutableData, UTType.png.identifier as CFString, 1, nil
        ) else { throw CocoaError(.coderInvalidValue) }
        CGImageDestinationAddImage(output, bitmap.image, nil)
        guard CGImageDestinationFinalize(output) else { throw CocoaError(.coderInvalidValue) }
        return data as Data
    }
}
#endif

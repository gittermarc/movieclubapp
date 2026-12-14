#if DEBUG
import Foundation

/// All sources are fixed session files. A URL is solely a cache key. The
/// mounted shell and the timed probes address separate keys for the same JPEGs.
actor PerformanceCacheSource {
    private let directory: URL
    private let files: [URL: URL]
    nonisolated let posterKeys: [URL]
    nonisolated let probes: [URL]
    nonisolated let movieIDs: [Int]
    private(set) var imageSourceCalls = 0
    private(set) var metadataSourceCalls = 0

    private static let widths: [MovieMetadataPresentation.PosterWidth] = [.w92, .w185, .w342, .w500]

    init(directory: URL, paths: [String]) {
        self.directory = directory
        var files: [URL: URL] = [:]
        var keys: [URL] = []
        var probes: [URL] = []
        for (index, path) in paths.enumerated() {
            for width in Self.widths {
                guard let key = MovieMetadataPresentation.posterURL(path: path, width: width) else {
                    preconditionFailure("Ungültiger lokaler Testposterpfad")
                }
                let file = directory.appendingPathComponent("\(width.rawValue)-\(index).jpg")
                files[key] = file
                keys.append(key)
                if width == .w500 {
                    let probe = URL(string: "https://cache.invalid/probe-\(index).jpg")!
                    files[probe] = file
                    probes.append(probe)
                }
            }
        }
        self.files = files
        self.posterKeys = keys
        self.probes = probes
        self.movieIDs = paths.indices.map { 8_100_000 + $0 }
    }

    func prepare() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        for (index, id) in movieIDs.enumerated() {
            for width in Self.widths {
                try Task.checkCancellation()
                guard let pixels = Int(width.rawValue.dropFirst()) else { throw URLError(.badURL) }
                let file = directory.appendingPathComponent("\(width.rawValue)-\(index).jpg")
                try PerformancePoster.write(index: index, width: pixels, to: file)
            }
            let cast = (0..<8).map { actor in
                TMDbCast(id: 8_300_000 + actor, name: "Testperson \(actor)", popularity: 12,
                         character: "Rolle \(actor)", profile_path: nil)
            }
            let details = TMDbMovieDetails(id: id, title: "Lokaler Metadatenfilm \(index)",
                overview: String(repeating: "Synthetische Sammlung für den lokalen Filmclub. ", count: 8),
                runtime: 92 + index, vote_average: 7.3, credits: TMDbCredits(cast: cast, crew: []),
                genres: [TMDbGenre(id: 18, name: "Drama"), TMDbGenre(id: 35, name: "Komödie")])
            try encoder.encode(details).write(to: metadataFile(id), options: .atomic)
        }
    }

    func image(_ key: URL) throws -> Data {
        guard let file = files[key] else { throw URLError(.unsupportedURL) }
        if probes.contains(key) { imageSourceCalls += 1 }
        return try Data(contentsOf: file)
    }

    func details(_ id: Int) throws -> TMDbMovieDetails {
        guard movieIDs.contains(id) else { throw URLError(.unsupportedURL) }
        metadataSourceCalls += 1
        return try read(id)
    }

    // The optional backlog endpoint uses the same local templates without
    // touching the measured repository's disk cache or source counter.
    func credits(_ id: Int) throws -> TMDbCredits {
        guard let first = movieIDs.first, id >= first,
              let value = try read(movieIDs[(id - first) % movieIDs.count]).credits else {
            throw URLError(.cannotDecodeContentData)
        }
        return value
    }

    private func read(_ id: Int) throws -> TMDbMovieDetails {
        try JSONDecoder().decode(TMDbMovieDetails.self, from: Data(contentsOf: metadataFile(id)))
    }

    private func metadataFile(_ id: Int) -> URL {
        directory.appendingPathComponent("details-\(id).json")
    }
}
#endif

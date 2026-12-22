#if DEBUG && targetEnvironment(simulator)
internal import SwiftUI
@testable import filmfreaks

@MainActor
final class LibraryPosterTrace {
    var style: AppearanceSurfaceStyle?
}

/// Fixed slot widths isolate surface changes from genuine grid resizing.
struct LibraryPosterTriplet: View {
    let trace: LibraryPosterTrace
    @ContentLibraryTheme private var theme
    private let normal = Movie(title: "Filmliste", year: "2026", posterPath: "/normal.png")
    private let compact = Movie(title: "Kompakt", year: "2026", posterPath: "/compact.png")
    private let grid = Movie(title: "Raster", year: "2026", posterPath: "/grid.png")

    init(trace: LibraryPosterTrace) {
        self.trace = trace
    }

    var body: some View {
        VStack {
            ContentMovieRowView(movie: normal)
            ContentCompactMovieRowView(movie: compact)
            ContentPosterGridCellView(movie: grid).frame(width: 140)
        }
        .frame(width: 320)
        .onChange(of: theme.palette?.style, initial: true) { _, style in
            trace.style = style
        }
    }
}
#endif

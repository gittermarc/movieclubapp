import Foundation
import Testing
internal import SwiftUI
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct PosterConsumerSizingTests {
    @Test func zeroGeometryNeverFallsBackToAnUnpreparedOriginal() async throws {
        let fixture = PosterConsumerTestHost()
        defer { fixture.close() }
        try await fixture.show(PreparedPosterImage(path: "/zero.png", pointSize: .zero) { _ in Color.clear })
        try await dataSafetyEventually("The zero-sized consumer must finish as empty without a transport.") {
            fixture.probe.phases.contains { $0.0.url == nil && $0.1 == .empty }
        }
        #expect(fixture.probe.accepted.isEmpty)
        #expect(!fixture.probe.phases.contains { $0.1 == .loading })
    }

    @Test func actualListSearchAndActivityConsumersPassPhysicalSizesAndKeepLegacyScale() async throws {
        let fixture = PosterConsumerTestHost()
        defer { fixture.close() }
        let event = GroupActivityEvent(kind: .movieAdded, date: Date(), actorName: "Unbekannt", actorId: nil,
            movieId: UUID(), movieTitle: "Aktivität", movieYear: "2026", posterPath: "/activity.png", ratingValue: nil)
        let result = TMDbMovieResult(id: 87001, title: "Suchtreffer", release_date: "2026-01-01",
                                    vote_average: 7, poster_path: "/search.png")
        try await fixture.show(VStack {
            ContentCompactMovieRowView(movie: Movie(title: "Kompakt", year: "2026", posterPath: "/compact.png"))
            ContentMovieRowView(movie: Movie(title: "Karte", year: "2026", posterPath: "/card.png"))
            GroupActivityRowView(event: event)
            MovieSearchResultCardView(result: result, isInWatched: false, isInBacklog: false,
                onOpenDetail: {}, onAddToWatched: {}, onAddToBacklog: {})
        }.frame(width: 380))
        try await dataSafetyEventually("All four actual fixed-size consumers must accept local bitmaps.") {
            ["compact.png", "card.png", "activity.png", "search.png"].allSatisfy { fixture.probe.last($0) != nil }
        }
        try fixture.expectTarget("compact.png", points: CGSize(width: 34, height: 50))
        try fixture.expectTarget("card.png", points: CGSize(width: 50, height: 75))
        try fixture.expectTarget("activity.png", points: CGSize(width: 28, height: 42))
        try fixture.expectTarget("search.png", points: CGSize(width: 76, height: 114))
    }

    @Test func gridKeepsNaturalHeightAndUsesNewSizeDuringResizeAndReturn() async throws {
        let fixture = PosterConsumerTestHost()
        defer { fixture.close() }
        try await fixture.show(PosterResizableGridFixture(probe: fixture.probe))
        try await dataSafetyEventually("The grid's actual poster overlay must receive its first width.") {
            fixture.probe.last("grid.png") != nil
        }
        try fixture.expectTarget("grid.png", points: CGSize(width: 140, height: 210))
        #expect(fixture.probe.gridSize.height > 210)
        for width in [CGFloat(200), CGFloat(140)] {
            fixture.probe.width = width
            let target = ImagePixelSize(pointSize: CGSize(width: width, height: width * 1.5), displayScale: 3)
            try await dataSafetyEventually("A resized grid must accept exactly its newly offered poster size.") {
                fixture.probe.last("grid.png")?.target == target
            }
            try fixture.expectTarget("grid.png", points: CGSize(width: width, height: width * 1.5))
            #expect(fixture.probe.gridSize.height > width * 1.5)
        }
    }

    @Test func discoveryWrapperMeasuresThePosterAfterRealCardPadding() async throws {
        let fixture = PosterConsumerTestHost()
        defer { fixture.close() }
        let result = TMDbMovieResult(id: 87002, title: "Entdecken", release_date: "2026-01-01",
                                    vote_average: 7, poster_path: "/discovery.png")
        try await fixture.show(ScrollView(.horizontal) {
            LazyHStack(alignment: .top) {
                MovieSearchDiscoveryCardView(result: result, isInWatched: false, isInBacklog: false,
                    onOpenDetail: {}, onAddToWatched: {}, onAddToBacklog: {})
            }
        }.frame(width: 380, height: 500))
        try await dataSafetyEventually("The active discovery wrapper must load its measured poster.") {
            fixture.probe.last("discovery.png") != nil
        }
        let width = CGFloat(168) - 2 * fixture.settings.metrics.cardPadding
        try fixture.expectTarget("discovery.png", points: CGSize(width: width, height: width * 1.5))
    }
}

private struct PosterResizableGridFixture: View {
    @ObservedObject var probe: PosterConsumerTestProbe

    var body: some View {
        ContentPosterGridCellView(movie: Movie(title: "Vollständiger Titel unter dem Poster", year: "2026", posterPath: "/grid.png"))
            .frame(width: probe.width)
            .onGeometryChange(for: CGSize.self, of: { $0.size }) { probe.gridSize = $0 }
    }
}

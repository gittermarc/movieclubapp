import Foundation
internal import SwiftUI
import UIKit
import Testing
@testable import filmfreaks

@MainActor
struct ClubRatingDraftLayoutTests {
    @Test func longDraftRowsGrowNaturallyAtAccessibilitySizesWithoutAReviewExcerpt() async throws {
        let fixture = try ClubRatingDraftIntegrationFixture()
        defer { fixture.dispose() }
        let id = fixture.base.data.uuid(1)
        let movie = fixture.base.data.movie(1,
            title: "Ein vollständiger sehr langer Filmtitel für schmale Fenster und besonders große Schrift")
        try await fixture.prepare(movies: [movie])
        try await fixture.stage(id)
        let row = try #require(fixture.presentation.preview.first)
        let view = ClubRatingDraftRow(row: row, context: fixture.home.context, resume: { _ in })
        let regular = height(view, width: 300, size: .large, fixture: fixture)
        let accessible = height(view, width: 300, size: .accessibility5, fixture: fixture)
        #expect(regular.isFinite && regular >= 44)
        #expect(accessible.isFinite && accessible > regular)
        #expect(height(view, width: 1_024, size: .large, fixture: fixture).isFinite)
        #expect(fixture.base.movies.movies.first?.ratings.isEmpty == true)
        #expect(fixture.home.missingRatingCount == 1)
    }

    private func height<V: View>(_ view: V, width: CGFloat, size: DynamicTypeSize,
                                 fixture: ClubRatingDraftIntegrationFixture) -> CGFloat {
        let host = UIHostingController(rootView: view
            .environmentObject(fixture.base.settings)
            .environment(\.dynamicTypeSize, size)
            .environment(\.cachedImageClient, CachedImageClient(load: { _, target in
                .bitmap(try await ImagePreparationWorker.shared.prepare(ImageArtworkTestSupport.png,
                    target: target ?? ImageArtworkTestSupport.target))
            })))
        return host.sizeThatFits(in: CGSize(width: width, height: 50_000)).height
    }
}

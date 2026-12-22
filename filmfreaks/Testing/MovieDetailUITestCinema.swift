#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI

/// The ordinary test destination substitutes the person and trailer screens.
/// The comparison has no videos and exercises the real sheets with local data.
struct MovieDetailUITestCinema: ViewModifier {
    @ObservedObject var coordinator: MovieMetadataLoadCoordinator
    @State private var initialRequest: UUID?
    @State private var acceptedImages = Set<String>()

    @ViewBuilder
    func body(content: Content) -> some View {
        if RatingDraftUITestConfiguration.detailCinemaPreset != nil {
            content
                .environment(\.movieDetailPresentationOverrides, nil)
                .environment(\.personSheetTestClient, PersonSheetTestClient(load: { id in
                    try MovieDetailUITestCinemaData.person(id: id)
                }))
                .environment(\.cachedImageClient, images)
                .onChange(of: coordinator.details?.id, initial: true) { _, value in
                    if value != nil, initialRequest == nil { initialRequest = coordinator.fullLoadRequestID }
                }
                .overlay(alignment: .topLeading) {
                    VStack {
                        AppShellUITestClubPaletteProbe()
                        Text(verbatim: payload)
                            .font(.system(size: 3))
                            .foregroundStyle(Color.clear)
                            .accessibilityIdentifier("movie.detail.fixture.payload")
                    }
                    .allowsHitTesting(false)
                }
        } else {
            content
        }
    }

    private var payload: String {
        guard let details = coordinator.details, let initialRequest, !coordinator.isLoadingDetails else {
            return "loading"
        }
        guard initialRequest == coordinator.fullLoadRequestID else { return "reloaded" }
        if let backdrop = details.backdrop_path, let poster = details.poster_path {
            guard acceptedImages.contains(backdrop), acceptedImages.contains(poster) else { return "images" }
            return "\(details.id)-artwork"
        }
        return details.backdrop_path == nil && details.poster_path == nil ? "\(details.id)-empty" : "partial"
    }

    private var images: CachedImageClient {
        CachedImageClient(load: { url, _ in
            switch url.lastPathComponent {
            case "kino-hintergrund.png": return .data(AppShellUITestBrowsingArtwork.png)
            case "kino-plakat.png", "person.png", "anbieter.png": return .data(AppShellUITestArtworkData.png)
            default: throw URLError(.fileDoesNotExist)
            }
        }, observe: { request, phase in
            guard phase == .success, let file = request.url?.lastPathComponent else { return }
            acceptedImages.insert("/" + file)
        })
    }
}
#endif

#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

/// Real opening gates and image catalog. Only the local drawings from the
/// isolated September history are available, even after an explicit choice.
@MainActor
final class YearInReviewCoverProbe {
    typealias Club = YearInReviewHistory
    let gate = SnapshotBuildTestGate()
    var delayed = false
    var missing = false
    var permission: YearInReviewCoverGrant?
    private(set) var resolved: [UUID] = []
    private(set) var reads: [YearInReviewImageEvidence] = []
    private(set) var remote = 0

    init(_ poster: ShellYearPoster = .tide) {
        permission = YearInReviewCoverGrant(filmID: Club.id(poster.rawValue), posterPath: poster.path)
    }

    var policy: YearInReviewCoverPolicy {
        YearInReviewCoverPolicy { [self] winner in
            resolved.append(winner)
            return permission
        }
    }

    var client: YearInReviewImageClient {
        YearInReviewImageClient(load: { [self] evidence, spec in
            try await local(evidence, spec)
        }, posterLoader: { [self] _, _ in
            await attemptedDownload()
            throw CancellationError()
        })
    }

    private func attemptedDownload() { remote += 1 }

    private func local(_ evidence: YearInReviewImageEvidence, _ spec: YearInReviewImageSpec) async throws
        -> PreparedImageBitmap? {
        reads.append(evidence)
        #expect(spec.kind == .poster)
        #expect(spec.target == ImagePixelSize(pixelsWide: 480, pixelsHigh: 720))
        #expect(evidence.tmdbID == nil && evidence.castIDs.isEmpty && evidence.directorID == nil)
        guard !missing, let poster = ShellYearPoster.allCases.first(where: { $0.path == evidence.posterPath })
        else { return nil }
        let pixels = try await poster.render(spec.target)
        if delayed { await gate.holdFirstBuild() }
        return pixels
    }

    func open(_ setup: YearInReviewModelSetup, films: [Movie] = Club.watched,
              denied: Bool = false) async throws -> YearInReviewModel {
        try #require(DataSafetyRuntime.requiresIsolation && !DataSafetyRuntime.allowsLiveServices)
        setup.users.selectedUser = Club.a
        let group = setup.movies.currentGroupId
        setup.movies.movies = films.map { film in
            var row = film
            row.groupId = group
            row.posterPath = ShellYearPoster(rawValue: film.id.uuid.15)?.path
            row.tmdbId = 1000 + Int(film.id.uuid.15)
            return row
        }
        let clock = YearInReviewClock {
            YearInReviewMoment(now: setup.now, timeZone: setup.zone, locale: Locale(identifier: "de_DE"))
        }
        let model = YearInReviewModel(movies: setup.movies, users: setup.users,
                                      expected: setup.movies.ratingWriteContext, clock: clock,
                                      imageClient: client, coverPolicy: denied ? .denied : policy)
        model.start()
        _ = try await model.finishedSnapshot()
        return model
    }

    func select(in model: YearInReviewModel) throws -> UUID {
        model.openCard(generation: model.generation)
        let card = try #require(model.cardID)
        #expect(model.coverControl(cardID: card) == nil)
        model.setCardOption(.title, enabled: true, cardID: card)
        let offer = try #require(model.coverControl(cardID: card))
        try #require(offer.available && !offer.selected)
        offer.set(true)
        try #require(model.coverControl(cardID: card)?.selected == true)
        return card
    }

    func expectCoverFailure(_ model: YearInReviewModel, card: UUID) async throws {
        model.requestPreview(cardID: card)
        let work = try #require(model.previewTask)
        await work.value
        guard case .failed(.coverUnavailable) = model.cardPreview else {
            Issue.record("Ein fehlendes Cover muss die Freigabe sperren.")
            return
        }
        #expect(model.previewControls(cardID: card).sharing == nil)
        #expect(model.cardEditor?.isSelected(.title) == true)
        #expect(model.coverControl(cardID: card)?.selected == true)
    }
}
#endif

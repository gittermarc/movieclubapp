#if DEBUG && targetEnvironment(simulator)
import Foundation

/// Fail closed even if an unintended refresh is added later. Count attempts
/// at source boundaries, independently of repeated in-memory permission reads.
@MainActor
final class YearReviewMeasurementSources: MovieStoreCloudLoading, MovieCacheRecoveryLoading, MemberCloudReading {
    private let meter: YearReviewMeasurementMeter

    init(meter: YearReviewMeasurementMeter) { self.meter = meter }

    private func denied() -> CancellationError {
        meter.sourceAttempt()
        return CancellationError()
    }

    func mode(forGroupId groupId: String?) throws -> MovieStoreCloudMode { throw denied() }

    func fetchMovies(forGroupId groupId: String?) async throws -> MovieStoreCloudMovieSnapshot {
        throw denied()
    }

    func fetchRatings(forGroupId groupId: String?, movieIds: [UUID]) async throws -> MovieStoreCloudRatingSnapshot {
        throw denied()
    }

    func uploadInitialMovies(_ entries: [CloudMovieEntry], forGroupId groupId: String?) async throws {
        throw denied()
    }

    func fetchFullSnapshot(forGroupId groupId: String?) async throws -> MovieCacheRecoverySnapshot {
        throw denied()
    }

    func fetchMembers(forGroupId groupId: String) async throws -> [CloudKitUserStore.CloudMember] {
        throw denied()
    }

    func metadata(now: Date) -> OptionalMovieMetadataService {
        OptionalMovieMetadataService(transport: .init(
            credits: { [meter] _ in
                meter.sourceAttempt()
                throw CancellationError()
            },
            details: { [meter] _ in
                meter.sourceAttempt()
                throw CancellationError()
            }
        ), now: { now })
    }

    func observeRefresh(movies: MovieStore, users: UserStore) {
        movies.requestAppRefresh = { [meter] in meter.sourceAttempt() }
        users.requestAppRefresh = { [meter] in meter.sourceAttempt() }
        movies.performAppRefresh = { [meter] _, _ in meter.sourceAttempt() }
        users.performAppRefresh = { [meter] _, _ in meter.sourceAttempt() }
    }
}
#endif

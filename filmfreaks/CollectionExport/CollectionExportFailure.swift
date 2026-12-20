import Foundation

/// Local reasons only. Never include a record, a group key or a server message.
nonisolated enum CollectionExportFailure: Error, Equatable, Sendable {
    case unalignedStores
    case repairingCache
    case cacheLoadFailed
    case ratingRestoreFailed

    case invalidGroup
    case staleDiscovery
    case accountUnavailable
    case accessDenied
    case conflictingRoutes
    case lastKnown
    case unverifiedGroup

    case foreignMovie
    case duplicateMovieID
    case overlappingLists
}

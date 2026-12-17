import Foundation

nonisolated enum RatingDraftPathEntry: Equatable, Sendable {
    case missing
    case directory(device: UInt64?, inode: UInt64?, visible: Bool = true)
    case file
}

/// Lives for one operation on RatingDraftDiskStorage's queue. In a catalog
/// read, only the directory decision is shared between keys in the same group.
nonisolated struct RatingDraftPathResolver {
    private nonisolated enum Locations: Sendable {
        case single(URL)
        case separate(canonical: URL, collection: URL)
    }

    private let root: URL
    private let files: any RatingDraftFileAccess
    private var groups: [String: Result<Locations, any Error>] = [:]

    init(root: URL, files: any RatingDraftFileAccess) {
        self.root = root
        self.files = files
    }

    mutating func url(for key: RatingDraftKey) throws -> URL {
        guard let id = key.groupId, let uuid = UUID(uuidString: id), uuid.uuidString != id else {
            return GroupScopedStorage.ratingDraftURL(root: root, key: key)
        }

        let locations: Result<Locations, any Error>
        if let known = groups[id] {
            locations = known
        } else {
            locations = Result { try resolve(canonical: id, collection: uuid.uuidString) }
            groups[id] = locations
        }

        switch try locations.get() {
        case .single(let directory):
            return GroupScopedStorage.ratingDraftURL(in: directory, key: key)
        case .separate(let canonical, let collection):
            // Older drafts may already exist under either spelling. Never
            // shadow a file on write or resurrect a second copy after removal.
            let first = GroupScopedStorage.ratingDraftURL(in: canonical, key: key)
            let second = GroupScopedStorage.ratingDraftURL(in: collection, key: key)
            let primary = try files.draftEntry(at: first)
            let other = try files.draftEntry(at: second)
            switch (primary, other) {
            case (.missing, .missing), (.file, .missing): return first
            case (.missing, .file): return second
            case (.file, .file): throw RatingDraftPersistenceError.conflictingLocations
            default: throw RatingDraftPersistenceError.invalidLocation
            }
        }
    }

    private func resolve(canonical: String, collection: String) throws -> Locations {
        let first = GroupScopedStorage.groupDirectoryURL(root: root, groupId: canonical)
        let second = GroupScopedStorage.groupDirectoryURL(root: root, groupId: collection)
        let lower = try files.draftEntry(at: first)
        let upper = try files.draftEntry(at: second)
        switch (lower, upper) {
        case (.missing, .missing), (.directory, .missing):
            return .single(first)
        case (.missing, .directory):
            return .single(second)
        case let (.directory(device, inode, lowerVisible), .directory(otherDevice, otherInode, upperVisible)):
            // On a case-insensitive volume both lookups can reach a single
            // physical directory. Missing attributes cannot establish identity.
            if let device, let inode, device == otherDevice, inode == otherInode {
                // Use a spelling the directory creator will also recognise.
                guard lowerVisible || upperVisible else { throw RatingDraftPersistenceError.invalidLocation }
                return .single(upperVisible ? second : first)
            }
            return .separate(canonical: first, collection: second)
        default:
            throw RatingDraftPersistenceError.invalidLocation
        }
    }
}

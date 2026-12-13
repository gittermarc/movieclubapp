//
//  PersistenceManager.swift
//  filmfreaks
//
//  Created by Marc Fechner on 28.11.25.
//

import Foundation
import os

/// File-basierte Persistenz (Application Support) statt UserDefaults.
///
/// Motivation:
/// - große Arrays (Movies/Backlog/Users) nicht in UserDefaults serialisieren
/// - atomic writes
/// - group-scoped Daten (pro Invite-Code)
/// - Debounce gegen viele Writes bei kleinen UI-Änderungen
final class PersistenceManager {

    static let shared = PersistenceManager()

    enum Kind: String {
        case watchedMovies = "movies_watched"
        case backlogMovies = "movies_backlog"
        case users = "users"
    }

    private let log = Logger(subsystem: "filmfreaks", category: "Persistence")

    /// Debounce-Zeit für Writes
    private let debounceSeconds: TimeInterval

    private let writes: PersistenceWriteCoordinator

    /// Base Directory: ~/Library/Application Support/FilmFreaks/
    private let baseDir: URL
    private let userDefaults: UserDefaults

    /// Migration-Flag (UserDefaults bleibt für Kleinkram ok)
    private let migrationFlagKey = GroupScopedStorage.UserDefaultsKey.diskPersistenceMigration

    private init() {
        self.baseDir = Self.makeBaseDir()
        self.userDefaults = DataSafetyRuntime.defaults
        self.debounceSeconds = 0.55
        self.writes = PersistenceWriteCoordinator(fileAccess: AtomicPersistenceFileAccess())
        ensureDirectoryExists(baseDir)
        migrateFromUserDefaultsIfNeeded()
    }

    init(
        baseDir: URL,
        userDefaults: UserDefaults,
        debounceSeconds: TimeInterval = 0.55,
        fileAccess: (any PersistenceFileAccess)? = nil
    ) {
        self.baseDir = baseDir
        self.userDefaults = userDefaults
        self.debounceSeconds = debounceSeconds
        self.writes = PersistenceWriteCoordinator(fileAccess: fileAccess ?? AtomicPersistenceFileAccess())
        ensureDirectoryExists(baseDir)
        migrateFromUserDefaultsIfNeeded()
    }

    // MARK: - Public API

    /// The rating journal must share the cache's application-support root.
    var rootURL: URL { baseDir }

    // Stored outside any group cache, including the local default group.
    private var launchSelectionURL: URL {
        baseDir.appendingPathComponent("launch-selection-v1.json")
    }

    func loadLaunchSelection() throws -> AppLaunchSelection.Snapshot? {
        try readStrict(AppLaunchSelection.Snapshot.self, from: launchSelectionURL)
    }

    func saveLaunchSelection(_ selection: AppLaunchSelection.Snapshot) throws {
        try writeImmediately(selection, to: launchSelectionURL)
    }

    /// Replaces the two caches as one recoverable checkpoint. The retained backup
    /// contains the exact group directory and optional sync metadata. Journals and
    /// drafts are backed up but are never rewritten by this operation.
    @discardableResult
    func replaceMovieCachesForRecovery(
        watched: [Movie],
        backlog: [Movie],
        groupId: String?,
        metadata: Data? = nil
    ) throws -> URL {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .deferredToDate
        let directory = GroupScopedStorage.groupDirectoryURL(root: baseDir, groupId: groupId)
        return try writes.replaceMovieCachesForRecovery(
            watched: encoder.encode(watched),
            backlog: encoder.encode(backlog),
            groupDirectory: directory,
            backupRoot: baseDir.appendingPathComponent("recovery-backups", isDirectory: true),
            metadata: metadata
        )
    }

    /// Used only if the caller's post-write checkpoint validation fails before
    /// publishing the recovered arrays. Restores cache bytes, never sync intent.
    func rollbackMovieCacheRecovery(backupDirectory: URL, groupId: String?) throws {
        try writes.rollbackMovieCacheRecovery(
            backupDirectory: backupDirectory,
            groupDirectory: GroupScopedStorage.groupDirectoryURL(root: baseDir, groupId: groupId)
        )
    }

    // Movies

    func saveMovies(_ movies: [Movie], groupId: String?) {
        scheduleWrite(movies, to: fileURL(kind: .watchedMovies, groupId: groupId))
    }

    func loadMovies(groupId: String?) -> [Movie] {
        read([Movie].self, from: fileURL(kind: .watchedMovies, groupId: groupId)) ?? []
    }

    /// Returns only after the atomic cache replacement succeeds. Older deferred writes
    /// cannot run after this checkpoint and put an obsolete rating back on disk.
    func saveMoviesImmediately(_ movies: [Movie], groupId: String?) throws {
        try writeImmediately(movies, to: fileURL(kind: .watchedMovies, groupId: groupId))
    }

    /// Missing cache is empty; unreadable or corrupt cache is a recoverable error.
    func loadMoviesStrict(groupId: String?) throws -> [Movie] {
        try readStrict([Movie].self, from: fileURL(kind: .watchedMovies, groupId: groupId)) ?? []
    }

    // Backlog

    func saveBacklogMovies(_ movies: [Movie], groupId: String?) {
        scheduleWrite(movies, to: fileURL(kind: .backlogMovies, groupId: groupId))
    }

    func loadBacklogMovies(groupId: String?) -> [Movie] {
        read([Movie].self, from: fileURL(kind: .backlogMovies, groupId: groupId)) ?? []
    }

    func saveBacklogMoviesImmediately(_ movies: [Movie], groupId: String?) throws {
        try writeImmediately(movies, to: fileURL(kind: .backlogMovies, groupId: groupId))
    }

    func loadBacklogMoviesStrict(groupId: String?) throws -> [Movie] {
        try readStrict([Movie].self, from: fileURL(kind: .backlogMovies, groupId: groupId)) ?? []
    }

    // Users

    func saveUsers(_ users: [User], groupId: String?) {
        scheduleWrite(users, to: fileURL(kind: .users, groupId: groupId))
    }

    func loadUsers(groupId: String?) -> [User] {
        read([User].self, from: fileURL(kind: .users, groupId: groupId)) ?? []
    }

    /// Deletes all locally cached JSON files for a given group.
    ///
    /// Note: This does **not** affect CloudKit data. It only cleans up local disk persistence.
    func deleteGroupData(groupId: String?) {
        let groupDir = GroupScopedStorage.groupDirectoryURL(root: baseDir, groupId: groupId)

        do {
            try writes.deleteDirectory(groupDir)
        } catch {
            log.error("Delete group dir failed: \(groupDir.path, privacy: .public) – \(error.localizedDescription, privacy: .public)")
        }
    }

    // Selected User (klein → UserDefaults bleibt ok)

    private let selectedUserNameKey = GroupScopedStorage.UserDefaultsKey.selectedUserName

    func saveSelectedUserName(_ name: String?) {
        userDefaults.set(name, forKey: selectedUserNameKey)
    }

    func loadSelectedUserName() -> String? {
        userDefaults.string(forKey: selectedUserNameKey)
    }

    // MARK: - Internals

    private static func makeBaseDir() -> URL {
        GroupScopedStorage.applicationSupportRootURL()
    }

    private func fileURL(kind: Kind, groupId: String?) -> URL {
        let url = GroupScopedStorage.groupJSONFileURL(
            root: baseDir,
            groupId: groupId,
            fileName: "\(kind.rawValue).json"
        )
        ensureDirectoryExists(url.deletingLastPathComponent())
        return url
    }

    private func ensureDirectoryExists(_ dir: URL) {
        do {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        } catch {
            log.error("Could not create directory: \(dir.path, privacy: .public) – \(error.localizedDescription, privacy: .public)")
        }
    }

    private func read<T: Decodable>(_ type: T.Type, from url: URL) -> T? {
        do {
            guard let data = try writes.readDataIfPresent(at: url) else { return nil }
            return try decode(type, from: data)
        } catch {
            log.error("Read/decode failed: \(url.lastPathComponent, privacy: .public) – \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    private func readStrict<T: Decodable>(_ type: T.Type, from url: URL) throws -> T? {
        guard let data = try writes.readLatestDataIfPresent(at: url) else { return nil }
        return try decode(type, from: data)
    }

    /// Legacy migration can fill an absent file, but a failed decode/read must
    /// never be interpreted as permission to overwrite an existing original.
    private func isMissingForMigration(at url: URL) -> Bool {
        do {
            return try writes.readDataIfPresent(at: url) == nil
        } catch {
            log.error("Migration preserves unreadable file: \(url.lastPathComponent, privacy: .public) – \(error.localizedDescription, privacy: .public)")
            return false
        }
    }

    private func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .deferredToDate
        return try decoder.decode(type, from: data)
    }

    func fileURLForTesting(kind: Kind, groupId: String?) -> URL {
        fileURL(kind: kind, groupId: groupId)
    }

    func flushPendingWritesForTesting() {
        writes.flushPendingWrites()
    }

    /// Fixture teardown must cancel even a failed deferred snapshot before
    /// deleting its temporary root; otherwise a timer could recreate it later.
    func cancelPendingWritesForTesting() {
        writes.cancelPendingWrites()
    }

    private func writeNow<T: Encodable>(_ value: T, to url: URL) {
        do {
            try writeImmediately(value, to: url)
        } catch {
            log.error("Write failed: \(url.lastPathComponent, privacy: .public) – \(error.localizedDescription, privacy: .public)")
        }
    }

    private func writeImmediately<T: Encodable>(_ value: T, to url: URL) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .deferredToDate
        try writes.writeImmediately(encoder.encode(value), to: url)
    }

    private func scheduleWrite<T: Encodable & Sendable>(_ value: T, to url: URL) {
        do {
            try writes.schedule({
                let encoder = JSONEncoder()
                encoder.dateEncodingStrategy = .deferredToDate
                return try encoder.encode(value)
            }, to: url, after: debounceSeconds)
        } catch {
            log.error("Write scheduling failed: \(url.lastPathComponent, privacy: .public) – \(error.localizedDescription, privacy: .public)")
        }
    }

    // MARK: - Migration (UserDefaults → Files)

    private func migrateFromUserDefaultsIfNeeded() {
        let defaults = userDefaults
        guard defaults.bool(forKey: migrationFlagKey) == false else { return }

        // Wenn jemand frisch installiert, gibt's nichts zu migrieren.
        let hasOldMovies = defaults.data(forKey: GroupScopedStorage.UserDefaultsKey.legacyMovies) != nil
        let hasOldBacklog = defaults.data(forKey: GroupScopedStorage.UserDefaultsKey.legacyBacklogMovies) != nil
        let hasOldUsersV1 = defaults.data(forKey: GroupScopedStorage.UserDefaultsKey.legacyUsersV1) != nil

        // Users_... Keys (UserStore)
        let hasAnyOldUserKey = defaults.dictionaryRepresentation().keys.contains { $0.hasPrefix("Users_") }

        guard hasOldMovies || hasOldBacklog || hasOldUsersV1 || hasAnyOldUserKey else {
            defaults.set(true, forKey: migrationFlagKey)
            return
        }

        let currentGroupId = defaults.string(forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        let targetGroupId = (currentGroupId?.isEmpty == false) ? currentGroupId : nil

        log.info("Migration: UserDefaults → Files (targetGroupId=\(targetGroupId ?? "nil", privacy: .public))")

        // Movies (global v1 → group-scoped file für aktuelle Gruppe)
        if let data = defaults.data(forKey: GroupScopedStorage.UserDefaultsKey.legacyMovies) {
            if isMissingForMigration(at: fileURL(kind: .watchedMovies, groupId: targetGroupId)) {
                do {
                    let movies = try JSONDecoder().decode([Movie].self, from: data)
                    writeNow(movies, to: fileURL(kind: .watchedMovies, groupId: targetGroupId))
                } catch {
                    log.error("Migration decode movies failed: \(error.localizedDescription, privacy: .public)")
                }
            }
        }

        if let data = defaults.data(forKey: GroupScopedStorage.UserDefaultsKey.legacyBacklogMovies) {
            if isMissingForMigration(at: fileURL(kind: .backlogMovies, groupId: targetGroupId)) {
                do {
                    let movies = try JSONDecoder().decode([Movie].self, from: data)
                    writeNow(movies, to: fileURL(kind: .backlogMovies, groupId: targetGroupId))
                } catch {
                    log.error("Migration decode backlog failed: \(error.localizedDescription, privacy: .public)")
                }
            }
        }

        // Users: einmal global v1 (falls noch verwendet wurde)
        if let data = defaults.data(forKey: GroupScopedStorage.UserDefaultsKey.legacyUsersV1) {
            if isMissingForMigration(at: fileURL(kind: .users, groupId: targetGroupId)) {
                do {
                    let users = try JSONDecoder().decode([User].self, from: data)
                    writeNow(users, to: fileURL(kind: .users, groupId: targetGroupId))
                } catch {
                    log.error("Migration decode users.v1 failed: \(error.localizedDescription, privacy: .public)")
                }
            }
        }

        // Users_... Keys pro bekannte Gruppe
        var groupIdsToMigrate: Set<String?> = [nil, targetGroupId]

        if let knownGroupsData = defaults.data(forKey: GroupScopedStorage.UserDefaultsKey.knownGroups) {
            if let known = try? JSONDecoder().decode([GroupInfo].self, from: knownGroupsData) {
                for g in known {
                    groupIdsToMigrate.insert(g.id)
                }
            }
        }

        for gid in groupIdsToMigrate {
            let key = GroupScopedStorage.UserDefaultsKey.legacyUsers(groupId: gid)

            guard let data = defaults.data(forKey: key) else { continue }
            guard isMissingForMigration(at: fileURL(kind: .users, groupId: gid)) else { continue }

            do {
                let users = try JSONDecoder().decode([User].self, from: data)
                writeNow(users, to: fileURL(kind: .users, groupId: gid))
            } catch {
                log.error("Migration decode \(key, privacy: .public) failed: \(error.localizedDescription, privacy: .public)")
            }
        }

        // Wir lassen die alten Keys bewusst erstmal stehen (Rollback-freundlich).
        defaults.set(true, forKey: migrationFlagKey)
        log.info("Migration done")
    }
}

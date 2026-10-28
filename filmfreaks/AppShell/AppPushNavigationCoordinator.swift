import Foundation
import Combine

/// Personal reminder authority is checked separately from transient group reads.
/// The caller owns the original profile/source epochs and may rebase them only
/// for this request's deliberate group activation.
nonisolated enum AppPushNavigationStage: Equatable, Sendable {
    case beforeResolution
    case beforeActivation
    case afterActivation
    case refreshFailed
    case afterRefresh
}

nonisolated enum AppPushNavigationError: LocalizedError, Sendable {
    case unknownGroup
    case noPermission
    case temporarilyUnavailable

    var errorDescription: String? {
        switch self {
        case .unknownGroup: return "Die Gruppe dieser Mitteilung ist nicht mehr verfügbar. Öffne deine Gruppen und prüfe deinen Zugang."
        case .noPermission: return "Du hast derzeit keinen Zugriff auf die Gruppe dieser Mitteilung. Bitte prüfe deinen iCloud-Zugang und die Gruppeneinladung."
        case .temporarilyUnavailable: return "Die Gruppe dieser Mitteilung konnte gerade nicht geladen werden. Bitte versuche es erneut, wenn iCloud erreichbar ist."
        }
    }
}

/// The fixture supplies local services while exercising the same real shell and handoff.
@MainActor
struct AppPushNavigationServices {
    let resolveGroup: @MainActor (String) async throws -> GroupContext
    let refresh: @MainActor (MovieRatingWriteContext) async throws -> Void
    let isGroupResolutionCurrent: @MainActor () -> Bool
    let didActivateGroup: @MainActor () -> Void
    let onFailure: @MainActor (Error) -> Bool

    init(resolveGroup: @escaping @MainActor (String) async throws -> GroupContext,
         refresh: @escaping @MainActor (MovieRatingWriteContext) async throws -> Void,
         isGroupResolutionCurrent: @escaping @MainActor () -> Bool = { @MainActor in true },
         didActivateGroup: @escaping @MainActor () -> Void = { @MainActor in },
         onFailure: @escaping @MainActor (Error) -> Bool = { @MainActor _ in false }) {
        self.resolveGroup = resolveGroup
        self.refresh = refresh
        self.isGroupResolutionCurrent = isGroupResolutionCurrent
        self.didActivateGroup = didActivateGroup
        self.onFailure = onFailure
    }
}

/// A request generation plus full activation makes delayed A -> B -> A work powerless.
@MainActor
final class AppPushNavigationCoordinator: ObservableObject {
    private var generation = UUID()
    private var task: Task<Void, Never>?

    func cancel() {
        generation = UUID()
        task?.cancel()
        task = nil
    }

    func start(request: AppPushInbox.Request, initialContext: MovieRatingWriteContext,
               services: AppPushNavigationServices,
               currentContext: @escaping () -> MovieRatingWriteContext,
               protect: @escaping @MainActor (@escaping @MainActor () -> Void) -> Void = { @MainActor operation in operation() },
               activate: @escaping (GroupContext) -> MovieRatingWriteContext,
               complete: @escaping (MovieRatingWriteContext?, String?) -> Void,
               admission: @escaping @MainActor (AppPushNavigationStage) -> String? = { @MainActor _ in nil }) {
        cancel()
        let token = generation
        task = Task { @MainActor [weak self] in
            guard self?.generation == token, !Task.isCancelled,
                  currentContext() == initialContext else { return }
            guard Self.admit(.beforeResolution, admission: admission, complete: complete) else { return }
            do {
                let group = try await services.resolveGroup(request.groupID)
                guard self?.generation == token, !Task.isCancelled,
                      currentContext() == initialContext else { return }
                guard Self.admit(.beforeActivation, admission: admission, complete: complete) else { return }
                guard services.isGroupResolutionCurrent() else {
                    Self.finishFailure(AppPushNavigationError.temporarilyUnavailable,
                                       services: services, complete: complete)
                    return
                }
                guard group.id == request.groupID, Self.isValid(group) else {
                    complete(nil, AppPushNavigationError.unknownGroup.localizedDescription)
                    return
                }
                protect { [weak self] in
                    guard let self, self.generation == token, currentContext() == initialContext else { return }
                    guard Self.admit(.beforeActivation, admission: admission, complete: complete) else { return }
                    guard services.isGroupResolutionCurrent() else {
                        Self.finishFailure(AppPushNavigationError.temporarilyUnavailable,
                                           services: services, complete: complete)
                        return
                    }
                    let activation = activate(group)
                    services.didActivateGroup()
                    guard Self.admit(.afterActivation, admission: admission, complete: complete) else { return }
                    self.refresh(activation: activation, token: token, services: services,
                                 currentContext: currentContext, protect: protect, admission: admission, complete: complete)
                }
            } catch {
                guard self?.generation == token, !Task.isCancelled,
                      currentContext() == initialContext else { return }
                guard Self.admit(.beforeActivation, admission: admission, complete: complete) else { return }
                Self.finishFailure(error, services: services, complete: complete)
            }
        }
    }

    private func refresh(activation: MovieRatingWriteContext, token: UUID,
                         services: AppPushNavigationServices,
                         currentContext: @escaping () -> MovieRatingWriteContext,
                         protect: @escaping @MainActor (@escaping @MainActor () -> Void) -> Void,
                         admission: @escaping @MainActor (AppPushNavigationStage) -> String?,
                         complete: @escaping (MovieRatingWriteContext?, String?) -> Void) {
        task = Task { @MainActor [weak self] in
            guard self?.generation == token, !Task.isCancelled, currentContext() == activation else { return }
            guard Self.admit(.afterActivation, admission: admission, complete: complete) else { return }
            guard services.isGroupResolutionCurrent() else {
                Self.finishFailure(AppPushNavigationError.temporarilyUnavailable,
                                   services: services, complete: complete)
                return
            }
            do {
                try await services.refresh(activation)
            } catch {
                guard self?.generation == token, !Task.isCancelled,
                      currentContext() == activation else { return }
                guard Self.admit(.refreshFailed, admission: admission, complete: complete) else { return }
                Self.finishFailure(error, services: services, complete: complete)
                return
            }
            guard self?.generation == token, !Task.isCancelled, currentContext() == activation else { return }
            guard Self.admit(.afterRefresh, admission: admission, complete: complete) else { return }
            guard services.isGroupResolutionCurrent() else {
                Self.finishFailure(AppPushNavigationError.temporarilyUnavailable,
                                   services: services, complete: complete)
                return
            }
            protect { [weak self] in
                guard self?.generation == token, currentContext() == activation else { return }
                guard Self.admit(.afterRefresh, admission: admission, complete: complete) else { return }
                guard services.isGroupResolutionCurrent() else {
                    Self.finishFailure(AppPushNavigationError.temporarilyUnavailable,
                                       services: services, complete: complete)
                    return
                }
                complete(activation, nil)
            }
        }
    }

    /// A personal identity/source rejection is terminal for this explicit open
    /// attempt. It must never enter the global refresh-recovery pause path.
    private static func admit(_ stage: AppPushNavigationStage,
                              admission: @MainActor (AppPushNavigationStage) -> String?,
                              complete: (MovieRatingWriteContext?, String?) -> Void) -> Bool {
        guard let message = admission(stage) else { return true }
        complete(nil, message)
        return false
    }

    private static func finishFailure(_ error: Error, services: AppPushNavigationServices,
                                      complete: (MovieRatingWriteContext?, String?) -> Void) {
        guard !services.onFailure(error) else { return }
        let message = (error as? LocalizedError)?.errorDescription
            ?? AppPushNavigationError.temporarilyUnavailable.localizedDescription
        complete(nil, message)
    }

    static func isValid(_ group: GroupContext) -> Bool {
        !group.id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && group.zoneName == "group.\(group.id)"
            && !group.ownerName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

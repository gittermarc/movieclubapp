import Foundation
import Combine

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
               complete: @escaping (MovieRatingWriteContext?, String?) -> Void) {
        cancel()
        let token = generation
        task = Task { @MainActor [weak self] in
            do {
                let group = try await services.resolveGroup(request.groupID)
                guard self?.generation == token, !Task.isCancelled,
                      currentContext() == initialContext else { return }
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
                    guard services.isGroupResolutionCurrent() else {
                        Self.finishFailure(AppPushNavigationError.temporarilyUnavailable,
                                           services: services, complete: complete)
                        return
                    }
                    let activation = activate(group)
                    services.didActivateGroup()
                    self.refresh(activation: activation, token: token, services: services,
                                 currentContext: currentContext, protect: protect, complete: complete)
                }
            } catch {
                guard self?.generation == token, !Task.isCancelled,
                      currentContext() == initialContext else { return }
                Self.finishFailure(error, services: services, complete: complete)
            }
        }
    }

    private func refresh(activation: MovieRatingWriteContext, token: UUID,
                         services: AppPushNavigationServices,
                         currentContext: @escaping () -> MovieRatingWriteContext,
                         protect: @escaping @MainActor (@escaping @MainActor () -> Void) -> Void,
                         complete: @escaping (MovieRatingWriteContext?, String?) -> Void) {
        task = Task { @MainActor [weak self] in
            guard self?.generation == token, !Task.isCancelled, currentContext() == activation else { return }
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
                Self.finishFailure(error, services: services, complete: complete)
                return
            }
            guard self?.generation == token, !Task.isCancelled, currentContext() == activation else { return }
            guard services.isGroupResolutionCurrent() else {
                Self.finishFailure(AppPushNavigationError.temporarilyUnavailable,
                                   services: services, complete: complete)
                return
            }
            protect { [weak self] in
                guard self?.generation == token, currentContext() == activation else { return }
                guard services.isGroupResolutionCurrent() else {
                    Self.finishFailure(AppPushNavigationError.temporarilyUnavailable,
                                       services: services, complete: complete)
                    return
                }
                complete(activation, nil)
            }
        }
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

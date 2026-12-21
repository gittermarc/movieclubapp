import Foundation
internal import SwiftUI

typealias CollectionExportShareSource = WindowActivitySource
typealias CollectionExportShareSourceRef = WindowActivitySourceRef
typealias CollectionExportShareBackground = WindowActivityBackground
typealias CollectionExportShareAnchor = WindowActivityAnchor<CollectionExportShareRoute>

/// Only the shell's concrete settings destination supplies this route.
@MainActor
struct CollectionExportShareRoute {
    weak var navigation: AppShellState?
    weak var handoff: AppRatingHandoffCoordinator?

    func owns(_ opening: CollectionExportOpening, in coordinator: AppRatingHandoffCoordinator) -> Bool {
        guard let navigation, handoff === coordinator, let context = navigation.context,
              navigation.feedbackMessage == nil, navigation.collectionExport.opening === opening else { return false }
        return navigation.collectionExport.destinationID(for: context) != nil
    }
}

extension WindowActivityAnchor where Route == CollectionExportShareRoute {
    static func capture(
        _ view: CollectionExportShareSource?, route: CollectionExportShareRoute,
        opening: CollectionExportOpening, handoff: AppRatingHandoffCoordinator
    ) -> CollectionExportShareAnchor? {
        bind(view, handoff: handoff, originID: opening.id) { [weak opening] coordinator in
            guard let opening else { return false }
            return route.owns(opening, in: coordinator)
        }
    }
}

private nonisolated struct CollectionExportShareRouteKey: EnvironmentKey {
    static let defaultValue: CollectionExportShareRoute? = nil
}

extension EnvironmentValues {
    var collectionExportShareRoute: CollectionExportShareRoute? {
        get { self[CollectionExportShareRouteKey.self] }
        set { self[CollectionExportShareRouteKey.self] = newValue }
    }
}

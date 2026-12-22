internal import SwiftUI

/// The existing stack supplies the path. Only its active window can mount a
/// fresh opening. Body evaluations and geometry changes never start a request.
struct CollectionExportDestination: View {
    @ObservedObject private var navigation: AppShellState
    @ObservedObject private var window: CollectionExportWindow
    @Environment(\.appRatingHandoff) private var handoff
    @EnvironmentObject private var movies: MovieStore
    @EnvironmentObject private var users: UserStore
    @EnvironmentObject private var groups: CloudKitGroupStore
    private let dependencies: CollectionExportDependencies

    init(navigation: AppShellState, dependencies: CollectionExportDependencies) {
        self.navigation = navigation
        self.window = navigation.collectionExport
        self.dependencies = dependencies
    }

    var body: some View {
        let target = window.destinationID(for: movies.ratingWriteContext)
        Group {
            if target != nil, let opening = window.opening {
                CollectionExportView(opening: opening)
                    .environment(\.collectionExportShareRoute, CollectionExportShareRoute(
                        navigation: navigation, handoff: handoff
                    ))
                    .id(opening.id)
            } else {
                Group {
                    if target != nil {
                        ProgressView("Sammlung wird geprüft")
                    } else {
                        ContentUnavailableView("Sammlung nicht verfügbar", systemImage: "doc")
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .modifier(CollectionExportSurface())
            }
        }
        .navigationTitle("Sammlung exportieren")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: target) {
            guard let target, navigation.collectionExport === window else { return }
            window.mount(target, movies: movies, users: users, groups: groups, dependencies: dependencies)
        }
    }
}

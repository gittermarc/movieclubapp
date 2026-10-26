import Combine
import Foundation
internal import SwiftUI

/// Reuses the supplied domain owners. Render, resize and search cause no reads.
private struct MovieSelectionFilterBinding: ViewModifier {
    @ObservedObject var session: MovieSelectionFilterSession
    let movies: [Movie]
    @EnvironmentObject private var movieStore: MovieStore
    @EnvironmentObject private var userStore: UserStore
    @Environment(\.movieSelectionMetadata) private var metadata

    func body(content: Content) -> some View {
        content
            .onAppear {
                session.bindActivationSources(movies: movieStore, users: userStore, metadata: metadata)
                update()
            }
            .onDisappear { session.suspendMetadataWork() }
            .onChange(of: movies) { _, _ in update() }
            .onChange(of: movieStore.ratingWriteContext) { _, _ in update() }
            .onChange(of: userStore.groupActivationID) { _, _ in update() }
            .onChange(of: userStore.users.map(\.id)) { _, _ in update() }
            .onChange(of: session.activationRevision) { _, _ in update() }
            .onReceive(userStore.$selectedUser.map { $0?.id }.removeDuplicates()) { memberID in
                update(memberID: memberID)
            }
            // Even an assignment to the same group creates a new full activation.
            // Invalidate synchronously, before the store's didSet adopts it.
            .onReceive(movieStore.$currentGroupId.dropFirst()) { _ in
                session.stop()
            }
    }

    private func update() { update(memberID: userStore.selectedUser?.id) }

    private func update(memberID: UUID?) {
        session.update(movies: movies, context: .init(context: movieStore.ratingWriteContext,
            memberID: memberID, profileActivationID: userStore.groupActivationID))
    }
}

extension View {
    func movieSelectionFilterSession(_ session: MovieSelectionFilterSession, movies: [Movie]) -> some View {
        modifier(MovieSelectionFilterBinding(session: session, movies: movies))
    }
}

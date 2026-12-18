#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import UIKit
import Testing
@testable import filmfreaks

extension RecommendationLayout {
    func checkFeedback() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let store = rig.makeStore()
        let context = try await rig.loadedContext(store)
        let collection = MovieSearchCollection(store: rig.movies, userStore: rig.users)
        let origin = MovieFeedbackActions.Origin.discovery(collection.actionContext, generation: MovieTasteClubFixture.id(29))
        let actions = MovieFeedbackActions()
        actions.hide(hit, in: store, visibility: store.visibility(for: context.writeContext), origin: origin) { true }
        try await dataSafetyEventually("Confirm the hide before measuring Undo") { !actions.busy }
        let receipt = try #require(actions.receipt)
        try await measure("Ausgeblendet", actions: [.undo]) {
            MovieFeedbackStatusView(store: store, actions: actions, writeContext: context.writeContext,
                                    origin: origin, isCurrent: { true })
        }
        try await measure("Einstellungen", actions: [.openSettings]) {
            NavigationStack {
                List { SettingsHiddenRecommendationsSectionView() }
                    .navigationDestination(for: SettingsDestination.self) { _ in
                        SettingsHiddenRecommendationsView()
                    }
            }
            .environmentObject(rig.movies)
            .environmentObject(rig.users)
            .environmentObject(store)
        }
        try await measure("Einblenden", actions: [.restore], texts: [.settingsTitle], scroll: .lastSection) {
            SettingsHiddenRecommendationsView()
                .environmentObject(rig.movies)
                .environmentObject(rig.users)
                .environmentObject(store)
        }

        rig.files.arm(.failWrite)
        actions.undo(receipt, in: store) { true }
        try await dataSafetyEventually("Surface the failed undo") { !actions.busy }
        try #require(actions.failure != nil)
        try await measure("Rücknahme erneut versuchen", actions: [.retry]) {
            MovieFeedbackStatusView(store: store, actions: actions, writeContext: context.writeContext,
                                    origin: origin, isCurrent: { true })
        }

        let settings = try #require(SettingsHiddenRecommendations(store))
        rig.files.arm(.failWrite)
        let result = await settings.restore(receipt.entry, in: store)
        let retry = try #require(result)
        try await measure("Einblenden erneut versuchen", actions: [.settingsRetry, .restore],
                          texts: [.settingsTitle], scroll: .lastSection) {
            SettingsHiddenRecommendationsView(probingRetry: retry)
                .environmentObject(rig.movies)
                .environmentObject(rig.users)
                .environmentObject(store)
        }
        try await measure("Neu laden", actions: [.reload]) {
            MovieFeedbackStatusView(store: store, actions: MovieFeedbackActions(),
                                    writeContext: context.writeContext, origin: origin, isCurrent: { true })
        }
        #expect(store.entries == [receipt.entry])
    }
}
#endif

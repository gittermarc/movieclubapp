import Foundation
import UIKit
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCompletionFormWindowTests {
    @Test func twoPresentedFormsAndDoubleConfirmationShareOneCommit() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let first = try MovieNightCompletionFormModel(event: f.event, coordinator: f.coordinator)
        let second = try MovieNightCompletionFormModel(event: f.event, coordinator: f.coordinator)
        let settings = DisplaySettings(defaults: f.resources.defaults)
        let windows = [makeWindow(first, fixture: f, settings: settings), makeWindow(second, fixture: f, settings: settings)]
        defer { for window in windows { window.isHidden = true; window.rootViewController = nil } }
        #expect(windows[0] !== windows[1])
        #expect(first.coordinator === second.coordinator)
        f.control.holdAt = .intent
        let action = Task { await first.confirm() }
        try await dataSafetyEventually("Das erste Formular muss die gemeinsame lokale Absicht sichern.") { f.control.stepGate.isHolding }
        let duplicate = Task { await first.confirm() }
        await duplicate.value
        #expect(first.isCommitting && !first.canEdit && !first.canConfirm)
        let secondAction = Task { await second.confirm() }
        try await dataSafetyEventually("Auch das zweite Formular muss denselben laufenden Auftrag erwarten.") { second.isCommitting }
        #expect(second.operationID == first.operationID)
        f.control.stepGate.release()
        await action.value
        await secondAction.value
        #expect(first.result?.isLocallyComplete == true && second.result?.isLocallyComplete == true)
        #expect(first.result?.operationID == second.result?.operationID)
        #expect(try f.journal.entries().count == 1)
        #expect(f.movies.movies.filter { $0.id == f.backlog.id }.count == 1)
        #expect(f.control.reached.filter { $0 == .movie }.count == 1)
        #expect(try f.movies.ratingJournal.entries(groupId: f.group).isEmpty)
        await f.cleanup()
    }

    @Test func anAcceptedDifferentWindowSelectionIsAVisibleConflict() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let first = try MovieNightCompletionFormModel(event: f.event, coordinator: f.coordinator)
        let second = try MovieNightCompletionFormModel(event: f.event, coordinator: f.coordinator)
        second.edit { $0.choice = .withoutMovie }
        f.control.holdAt = .intent
        let action = Task { await first.confirm() }
        try await dataSafetyEventually("Der erste Fensterauftrag muss angenommen sein.") { f.control.stepGate.isHolding }
        await second.confirm()
        #expect(second.message?.contains("geändert") == true)
        #expect(second.result?.isLocallyComplete != true)
        #expect(second.draft.choice == .withoutMovie)
        #expect(try f.journal.entries().values.first?.id == first.operationID)
        f.control.stepGate.release()
        await action.value
        #expect(first.result?.isLocallyComplete == true)
        #expect(f.nights.events(for: f.group).first?.completion?.actualMovie?.movieId == f.backlog.id)
        await f.cleanup()
    }

    private func makeWindow(_ model: MovieNightCompletionFormModel, fixture: CompletionWorkflowFixture,
                            settings: DisplaySettings) -> UIWindow {
        let view = NavigationStack {
            MovieNightCompletionFormView(model: model, onClose: {}, onSuccess: { _ in })
        }
        .environmentObject(fixture.movies!)
        .environmentObject(fixture.users!)
        .environmentObject(fixture.nights!)
        .environmentObject(settings)
        .environment(\.cachedImageClient, CachedImageClient(load: { _, _ in throw URLError(.notConnectedToInternet) }))
        let window: UIWindow
        if let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first {
            window = UIWindow(windowScene: scene)
        } else { window = UIWindow(frame: CGRect(x: 0, y: 0, width: 360, height: 780)) }
        window.rootViewController = UIHostingController(rootView: view)
        window.isHidden = false
        return window
    }
}

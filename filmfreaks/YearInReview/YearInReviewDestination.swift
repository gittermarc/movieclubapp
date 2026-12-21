import Foundation
internal import SwiftUI

struct YearInReviewDestination: View {
    let opening: YearInReviewOpening
    let clock: YearInReviewClock
    @Environment(\.yearInReviewImageClient) private var imageClient
    @EnvironmentObject private var movies: MovieStore
    @EnvironmentObject private var users: UserStore
    @State private var model: YearInReviewModel?

    var body: some View {
        Group {
            if let model {
                YearInReviewScreen(model: model)
            } else {
                Text("Wird berechnet")
            }
        }
        .onAppear {
            model = opening.start(movies: movies, users: users, clock: clock, imageClient: imageClient)
        }
    }
}

private struct YearInReviewScreen: View {
    @ObservedObject var model: YearInReviewModel

    var body: some View {
        if let editor = model.cardEditor, let id = model.cardID {
            YearInReviewCardEditorView(
                editor: editor,
                preview: model.previewControls(cardID: id),
                onToggle: { model.setCardOption($0, enabled: $1, cardID: id) },
                onClose: { model.closeCard(cardID: id) }
            )
            .navigationTitle("Karte zusammenstellen")
        } else {
            report
        }
    }

    private var report: some View {
        let token = model.generation
        let phase = model.visiblePhase
        let profile = model.profile
        // Keep the title during a year change or rename. A retired profile
        // has already returned to the club before the next view update.
        let showPersonal = model.perspective == .personal && (profile != nil || phase == .loading)
        return YearInReviewContentView(
            phase: phase,
            onSelect: { year in model.select(year: year, generation: token) },
            onRetry: {
                guard token == model.generation, model.visiblePhase == .unavailable else { return }
                model.retry()
            },
            profile: profile, personal: model.personal, isPersonalRequested: showPersonal,
            onPerspective: { model.select(perspective: $0, generation: token) },
            onOpenCard: model.canOpenCard ? { model.openCard(generation: token) } : nil
        )
        .navigationTitle(showPersonal ? "Mein Jahr" : "Unser Jahr")
    }
}

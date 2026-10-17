#if DEBUG
internal import SwiftUI

/// Test-only mutations remain reachable above the sheet while the real editor
/// stays mounted. None of these controls is included in production app routes.
@MainActor
struct RatingDraftUITestControls: View {
    @EnvironmentObject private var movieStore: MovieStore
    @ObservedObject var fixture: RatingDraftUITestFixture

    var body: some View {
        Menu("Testaktionen") {
            Button("Sortierung wechseln") { fixture.sortsDescending.toggle() }
                .accessibilityIdentifier("rating.fixture.sort")
            Button("Film aktualisieren") { fixture.refreshPrimaryMovie() }
                .accessibilityIdentifier("rating.fixture.refresh")
            Button("Ausgangszeile ausblenden") { fixture.hidesPrimaryMovie.toggle() }
                .accessibilityIdentifier("rating.fixture.filter")
            Button("Film entfernen") {
                movieStore.movies.removeAll { $0.id == RatingDraftUITestFixture.movieID }
            }
            .accessibilityIdentifier("rating.fixture.remove")
            Button("Profil wechseln") { fixture.switchMember() }
                .accessibilityIdentifier("rating.fixture.member")
            Button("Profil umbenennen") { fixture.renameMember() }
                .accessibilityIdentifier("rating.fixture.rename")
            Button("Gruppe wechseln") { fixture.switchGroup() }
                .accessibilityIdentifier("rating.fixture.group")
            Menu("Persönliche Filter") {
                Button("Meine Bewertung fehlt") { fixture.personalFilter = .missingOwnRating }
                    .accessibilityIdentifier("rating.fixture.missing")
                Button("Alle Bewertungen") { fixture.personalFilter = .all }
                    .accessibilityIdentifier("rating.fixture.allRatings")
                Button(fixture.showsBacklog ? "Gesehen anzeigen" : "Backlog anzeigen") {
                    fixture.showsBacklog.toggle()
                }
                .accessibilityIdentifier("rating.fixture.backlog")
                Button("Mitglied auswählen") { fixture.showsMemberPicker = true }
                    .accessibilityIdentifier("rating.fixture.selectMember")
                Button("Personenfilter wechseln") {
                    fixture.filterByUser = fixture.filterByUser == nil ? fixture.userStore.users.last : nil
                }
                    .accessibilityIdentifier("rating.fixture.personFilter")
                Button("Eigene Bewertung löschen") { Task { await fixture.deleteSelectedRating() } }
                    .accessibilityIdentifier("rating.fixture.deleteRating")
            }
            .accessibilityIdentifier("rating.fixture.personalActions")
            Button(fixture.failsDraftWrites ? "Entwurfsfehler beenden" : "Entwurfssicherung blockieren") {
                fixture.toggleDraftWriteFailure()
            }
            .accessibilityIdentifier("rating.fixture.draftFailure")
            Button("Entwurfsoperation fortsetzen") { fixture.releaseDraftOperations() }
                .accessibilityIdentifier("rating.fixture.releaseDraft")
        }
        .accessibilityIdentifier("rating.fixture.actions")
    }
}
#endif

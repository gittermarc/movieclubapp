#if DEBUG
internal import SwiftUI

@MainActor
struct RatingDraftUITestGroupPicker: View {
    @ObservedObject var fixture: RatingDraftUITestFixture

    var body: some View {
        NavigationStack {
            List {
                Button("Lokale Sammlung") {
                    if fixture.movieStore.currentGroupId != nil { fixture.switchGroup() }
                    fixture.showsGroupPicker = false
                }
                .accessibilityIdentifier("rating.fixture.pickGroup.local")
                Button("Offline-Testgruppe") {
                    if fixture.movieStore.currentGroupId == nil { fixture.switchGroup() }
                    fixture.showsGroupPicker = false
                }
                .accessibilityIdentifier("rating.fixture.pickGroup.other")
            }
            .navigationTitle("Gruppe auswählen")
        }
    }
}
#endif

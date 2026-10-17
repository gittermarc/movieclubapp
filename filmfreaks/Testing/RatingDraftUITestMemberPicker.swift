#if DEBUG
internal import SwiftUI

/// Used only when no editor is open. In-editor changes continue through the
/// production member menu and its required draft flush.
@MainActor
struct RatingDraftUITestMemberPicker: View {
    @EnvironmentObject private var userStore: UserStore
    @ObservedObject var fixture: RatingDraftUITestFixture

    var body: some View {
        NavigationStack {
            List(userStore.users) { member in
                Button(member.name) { fixture.selectMember(member.id) }
                    .accessibilityIdentifier("rating.fixture.pickMember.\(member.id.uuidString)")
            }
            .navigationTitle("Mitglied auswählen")
        }
    }
}
#endif

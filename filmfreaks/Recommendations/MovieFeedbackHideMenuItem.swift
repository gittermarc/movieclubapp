internal import SwiftUI

struct MovieFeedbackHideMenuItem: View {
    let movieID: Int
    let perform: @MainActor () -> Void

    var body: some View {
        Section {
            Button {
                perform()
            } label: {
                Label("Für mich ausblenden", systemImage: "eye.slash")
            }
            .accessibilityIdentifier("recommendations.hide.\(movieID)")
            .accessibilityHint("Nur für dein Profil in dieser Gruppe auf diesem Gerät.")
        } header: {
            Text("Nur für dein Profil in dieser Gruppe auf diesem Gerät")
        }
    }
}

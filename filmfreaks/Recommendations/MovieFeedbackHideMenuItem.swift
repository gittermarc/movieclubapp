internal import SwiftUI

struct MovieFeedbackHideMenuItem: View {
    @MovieSearchTheme private var theme
    let movieID: Int
    let perform: @MainActor () -> Void

    var body: some View {
        Section {
            Button {
                perform()
            } label: {
                Label {
                    Text("Für mich ausblenden")
                } icon: {
                    Image(systemName: "eye.slash").foregroundStyle(theme.action)
                }
            }
            .accessibilityIdentifier("recommendations.hide.\(movieID)")
            .accessibilityHint("Nur für dein Profil in dieser Gruppe auf diesem Gerät.")
        } header: {
            Text("Nur für dein Profil in dieser Gruppe auf diesem Gerät")
        }
    }
}

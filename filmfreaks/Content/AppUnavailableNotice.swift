internal import SwiftUI

/// Shared by the film, activity and timeline destinations. No dependency on
/// the missing selection, stores or an independently created settings object.
struct AppUnavailableNotice: View {
    let title: LocalizedStringKey
    let systemImage: String
    var message: LocalizedStringKey? = nil
    @MovieDetailTheme private var theme

    var body: some View {
        ContentUnavailableView {
            Label {
                Text(title).foregroundStyle(theme.text)
            } icon: {
                Image(systemName: systemImage)
                    .foregroundStyle(theme.palette?.accent ?? .secondary)
            }
        } description: {
            if let message {
                Text(message).foregroundStyle(theme.metadata)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background((theme.palette?.canvas ?? .clear).ignoresSafeArea())
    }
}

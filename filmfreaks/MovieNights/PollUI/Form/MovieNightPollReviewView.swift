internal import SwiftUI

/// The review reads the same ordered options that form the publication command.
struct MovieNightPollReviewView: View {
    @ObservedObject var model: MovieNightPollCreateModel
    let contextIsCurrent: Bool
    @Environment(\.timeZone) private var deviceZone
    @EnvironmentObject private var display: DisplaySettings
    @MovieNightTheme private var theme

    var body: some View {
        let options = model.draft.options
        let times = MovieNightPollTimes(options: options.map(\.value),
            planningTimeZoneID: model.draft.planningTimeZoneID, deviceTimeZone: deviceZone)
        VStack(alignment: .leading, spacing: 16) {
            MovieNightPollInvitationSection(input: model.draft.invitation,
                suggestion: model.draft.suggestedTitle, canEdit: model.canEdit && contextIsCurrent,
                isEditing: Binding(get: { model.isEditingInvitation }, set: model.setInvitationEditing),
                onApply: model.applyInvitation)
            VStack(alignment: .leading, spacing: 12) {
                Text("Deine Termine (\(options.count))").font(.headline).accessibilityAddTraits(.isHeader)
                ForEach(options) { option in
                    MovieNightPollTimeText(time: times.label(for: option.value))
                        .accessibilityIdentifier("movieNight.poll.review.option." + option.key)
                }
                Button(action: model.changeDates) {
                    Label("Termine ändern", systemImage: "calendar")
                        .fixedSize(horizontal: false, vertical: true).frame(minHeight: 44)
                }
                .appearanceSecondaryAction(display)
                .disabled(!contextIsCurrent || !model.canEdit || model.blocksHandoff)
                .accessibilityIdentifier("movieNight.poll.review.change")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14).movieNightCardSurface()
            Text("Nach der Veröffentlichung bleiben die Termine fest. Solange die Abstimmung offen ist, kannst du Titel und Notiz ändern. Deine Antwort gibst du danach selbst ab. Sie ist noch keine Zusage.")
                .font(.callout).foregroundStyle(theme.metadata).fixedSize(horizontal: false, vertical: true)
        }
    }
}

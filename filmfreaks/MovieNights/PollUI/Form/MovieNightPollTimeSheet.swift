import Foundation
internal import SwiftUI

struct MovieNightPollTimeSheet: View {
    @ObservedObject var model: MovieNightPollCreateModel
    @EnvironmentObject private var display: DisplaySettings
    @EnvironmentObject private var movies: MovieStore
    @EnvironmentObject private var users: UserStore
    @EnvironmentObject private var groups: CloudKitGroupStore
    @Environment(\.timeZone) private var deviceTimeZone
    @MovieNightTheme private var theme

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    if let session = model.timeSession {
                        content(session)
                            .disabled(!canEdit)
                            .appSectionReadableWidth(maximum: 600).padding(16)
                    }
                }
                .accessibilityIdentifier("movieNight.poll.time.scroll")
                .onChange(of: model.timeSession?.issue, initial: true) { _, issue in
                    if issue != nil { proxy.scrollTo("timeFeedback", anchor: .center) }
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen", action: model.cancelTime)
                        .accessibilityIdentifier("movieNight.poll.time.cancel")
                }
            }
            .fontDesign(display.preferredFontDesign)
            .movieNightPage(display)
        }
    }

    private var canEdit: Bool {
        _ = movies.ratingWriteContext
        _ = users.selectedUser
        _ = users.groupActivationID
        _ = groups.discovery
        return model.canEdit
    }

    private func content(_ session: MovieNightPollTimeSession) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            if !canEdit {
                Text("Die Gruppe oder dein Schreibzugang hat sich geändert. Deine bisherigen Termine bleiben erhalten. Schließe die Zeitwahl mit Abbrechen.")
            }
            header(session.target)
            MovieNightPollMinutePicker(time: Binding(
                get: { model.timeSession?.time ?? session.time }, set: model.updateTime))
            MovieNightPollTimeChoices(time: session.time, choose: model.updateTime, other: nil)
            if let issue = session.issue {
                MovieNightPollTimeFeedback(issue: issue, zone: model.planningZone,
                    selection: session.occurrences[issue.day], choose: { model.choose($0, for: issue) })
                    .id("timeFeedback")
            }
            actions(session.target)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder private func header(_ target: MovieNightPollTimeSession.Target) -> some View {
        switch target {
        case .shared:
            Text("Gemeinsame Startzeit").font(.title2.bold()).accessibilityAddTraits(.isHeader)
            Text("Die Änderung gilt für neue Tage und alle Termine mit gemeinsamer Startzeit. Einzelzeiten bleiben erhalten.")
                .font(.callout).foregroundStyle(theme.metadata)
        case .new(let day, let original):
            Text(day.stamp).font(.title2.bold()).accessibilityAddTraits(.isHeader)
            Text("Die gemeinsame Startzeit ist \(original.text) Uhr. Eine andere Uhrzeit gilt nur für diesen Tag.")
                .font(.callout).foregroundStyle(theme.metadata)
        case .existing(let option):
            MovieNightPollTimeText(time: MovieNightPollTimeLabel(date: option.value.startDate,
                planningTimeZoneID: model.draft.planningTimeZoneID, deviceTimeZone: deviceTimeZone))
                .font(.headline).accessibilityAddTraits(.isHeader)
            Text("Beim Ändern wird diese Uhrzeit zur Einzelzeit. Alle anderen Termine bleiben unverändert.")
                .font(.callout).foregroundStyle(theme.metadata)
        }
    }

    @ViewBuilder private func actions(_ target: MovieNightPollTimeSession.Target) -> some View {
        switch target {
        case .shared:
            primary("Gemeinsame Zeit übernehmen", key: "apply")
        case .new:
            primary("Termin hinzufügen", key: "add")
        case .existing(let option):
            primary("Uhrzeit ändern", key: "change")
            Button { model.commitTime(adding: true) } label: {
                actionLabel("Weitere Uhrzeit hinzufügen")
            }
            .appearanceSecondaryAction(display)
            .accessibilityIdentifier("movieNight.poll.time.add")
            if !option.isShared {
                Button(action: model.useSharedTime) {
                    actionLabel("Gemeinsame Zeit übernehmen (\(model.draft.sharedTime.text) Uhr)")
                }
                .appearanceSecondaryAction(display)
                .accessibilityIdentifier("movieNight.poll.time.apply")
            }
        }
    }

    private func primary(_ title: String, key: String) -> some View {
        Button { model.commitTime() } label: { actionLabel(title) }
            .appearancePrimaryAction(display)
            .accessibilityIdentifier("movieNight.poll.time." + key)
    }

    private func actionLabel(_ title: String) -> some View {
        Text(title).font(.headline).multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: 44)
    }
}

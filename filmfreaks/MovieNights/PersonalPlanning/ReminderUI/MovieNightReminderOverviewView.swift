import Foundation
internal import SwiftUI

/// A read-only projection in the existing planning stack. Edits use the same
/// reminder form and confirmed preference boundary as both detail hosts.
struct MovieNightReminderOverviewView: View {
    @MovieNightTheme private var theme
    let request: MovieNightReminderOverviewRequest
    @ObservedObject private var identity: MovieNightPresentationIdentity
    @EnvironmentObject private var movies: MovieStore
    @EnvironmentObject private var users: UserStore
    @EnvironmentObject private var nights: MovieNightStore
    @EnvironmentObject private var groups: CloudKitGroupStore
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.movieNightReminderServices) private var services
    @Environment(\.appRatingHandoff) private var handoff
    @Environment(\.appContextTransition) private var contextTransition
    @StateObject private var projection = MovieNightReminderProjectionModel()
    @StateObject private var presenter = MovieNightReminderPresentationModel()
    @State private var openingIssue: String?

    init(request: MovieNightReminderOverviewRequest) {
        self.request = request
        _identity = ObservedObject(wrappedValue: request.identity)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing) {
                scopeCard
                if identity.isCurrent {
                    currentContent
                } else {
                    Label("Die Gruppe oder das ausgewählte Profil wurde gewechselt. Öffne die Übersicht im aktuellen Planungsbereich erneut.",
                        systemImage: "person.crop.circle.badge.exclamationmark")
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("movieNight.reminderOverview.contextChanged")
                }
            }
            .appSectionReadableWidth()
            .padding(.horizontal, 16)
            .padding(.vertical, displaySettings.metrics.rowPadding)
        }
        .fontDesign(displaySettings.preferredFontDesign)
        .movieNightPage(displaySettings)
        .navigationTitle("Erinnerungswünsche")
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("movieNight.reminderOverview")
        .onAppear {
            projection.observe(groupID: request.scope.groupID, memberID: request.scope.memberID, services: services)
        }
        .onChange(of: identity.isRetired) { _, retired in
            if retired { presenter.invalidate(); openingIssue = nil }
        }
        .sheet(item: Binding(get: { presenter.presentation },
                            set: { if $0 == nil { presenter.requestDismissal() } }),
               onDismiss: { [token = presenter.dismissalToken] in
                   if let token { presenter.didDismiss(token: token) }
               }) { presentation in
            MovieNightReminderEditorView(model: presentation.session,
                onMount: { presenter.editorDidMount(token: presentation.id) },
                onAppear: { presenter.editorDidAppear(token: presentation.id) })
                .interactiveDismissDisabled()
        }
    }

    private var scopeCard: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Label("Auf diesem Gerät für \(request.scope.memberName)", systemImage: "person.crop.circle")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Text(request.scope.groupName).font(.subheadline)
            Text("Gruppe: \(request.scope.groupID)\nProfil: \(request.scope.memberID.uuidString)")
                .font(.caption).foregroundStyle(theme.metadata)
                .accessibilityIdentifier("movieNight.reminderOverview.scope")
            Text("Die Wünsche gehören genau zu dieser Gruppe und Profilkennung. Ein Gruppen- oder Profilwechsel überträgt sie nicht.")
                .font(.caption).foregroundStyle(theme.metadata)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(displaySettings.metrics.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .movieNightCardSurface()
    }

    @ViewBuilder
    private var currentContent: some View {
        if services == nil {
            Label("Die Erinnerungsbedienung ist in diesem Kontext nicht verfügbar.", systemImage: "bell.slash")
                .fixedSize(horizontal: false, vertical: true)
        } else if !projection.isLoadedFor(groupID: request.scope.groupID, memberID: request.scope.memberID),
                  projection.issue == nil {
            ProgressView("Wünsche werden gelesen")
        }
        if let issue = projection.issue {
            Label(issue, systemImage: "exclamationmark.triangle")
                .fixedSize(horizontal: false, vertical: true)
            Button("Wünsche erneut lesen") { projection.refresh() }
                .frame(minHeight: 44)
                .appearanceSecondaryAction(displaySettings)
        }
        if let openingIssue {
            Label(openingIssue, systemImage: "exclamationmark.triangle")
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("movieNight.reminderOverview.issue")
        }
        if let feedback = presenter.feedback, let key = presenter.feedbackKey,
           request.scope.contains(key) {
            Text(feedback).fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("movieNight.reminderOverview.feedback")
        }
        if projection.rows.isEmpty, projection.issue == nil,
           projection.isLoadedFor(groupID: request.scope.groupID, memberID: request.scope.memberID) {
            Text("Für dieses Profil in dieser Gruppe sind auf diesem Gerät noch keine Erinnerungswünsche gespeichert. Du kannst sie in den Filmabenddetails ausdrücklich wählen.")
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("movieNight.reminderOverview.empty")
        }
        ForEach(projection.rows.filter { request.scope.contains($0.key) }) { row in
            MovieNightReminderOverviewRow(row: row,
                canOpen: sourceEvent(for: row.key) != nil && services != nil,
                onOpen: { open(row.key) })
                .disabled(presenter.isBusy)
        }
        Text("Bereits beim System hinterlegte Hinweise können ohne geöffnete App erscheinen. Änderungen anderer Geräte werden erst berücksichtigt, wenn diese App den aktuellen Stand erhalten hat. Eine Zustellung ist nicht garantiert.")
            .font(.caption).foregroundStyle(theme.metadata)
            .fixedSize(horizontal: false, vertical: true)
        Text("Eine App-Erinnerung zu ändern oder auszuschalten entfernt keine externe Kalenderkopie. Spätere Filmabendänderungen aktualisieren Kalenderkopien nicht automatisch.")
            .font(.caption).foregroundStyle(theme.metadata)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func sourceEvent(for key: MovieNightReminderKey) -> MovieNightEvent? {
        guard identity.isCurrent, request.scope.contains(key) else { return nil }
        let events = nights.events(for: key.groupID).filter { $0.id == key.eventID && $0.groupId == key.groupID }
        return events.count == 1 ? events.first : nil
    }

    private func open(_ key: MovieNightReminderKey) {
        guard let services, let event = sourceEvent(for: key), !presenter.isBusy else { return }
        openingIssue = nil
        do {
            let admission = try MovieNightReminderReadLease(expectedEvent: event, context: identity.context,
                memberID: key.memberID, movies: movies, users: users, nights: nights, groups: groups,
                groupName: request.scope.groupName)
            presenter.request(admission: admission, services: services, handoff: handoff,
                contextTransition: contextTransition,
                canPresent: { identity.isCurrent })
        } catch {
            if identity.isCurrent { openingIssue = error.localizedDescription }
        }
    }
}

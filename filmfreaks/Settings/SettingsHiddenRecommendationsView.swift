internal import SwiftUI

struct SettingsHiddenRecommendationsView: View {
    @MovieDetailTheme private var theme
    @EnvironmentObject private var feedback: MovieFeedbackStore
    @EnvironmentObject private var display: DisplaySettings
    @EnvironmentObject private var movies: MovieStore
    @EnvironmentObject private var users: UserStore
    @State private var retry: SettingsHiddenRecommendations.Retry?

    var body: some View {
        List {
            if let list = SettingsHiddenRecommendations(feedback) {
                Section {
                    scope(list.context)
                    status(list)
                }
                .settingsRow()
                if let entries = list.state.snapshot?.entries {
                    if entries.isEmpty && list.state.phase == .ready {
                        Text("Keine ausgeblendeten Empfehlungen")
                            .accessibilityIdentifier("settings.hiddenRecommendations.empty")
                            .foregroundStyle(theme.text)
                            .settingsRow()
                    } else {
                        ForEach(entries, id: \.changeID) { entry in
                            row(entry, in: list)
                                .settingsRow()
                        }
                    }
                }
            } else {
                Text(feedback.state.error?.errorDescription
                     ?? "Wähle ein Mitglied der aktuellen Gruppe, um seine ausgeblendeten Empfehlungen zu sehen.")
                    .accessibilityIdentifier("settings.hiddenRecommendations.inactive")
                    .foregroundStyle(theme.text)
                    .settingsRow()
            }
        }
        .transaction { $0.animation = nil }
        .onChange(of: feedback.context) { _, _ in retry = nil }
        .listStyle(.insetGrouped)
        .settingsSurface()
        .navigationTitle("Ausgeblendete Empfehlungen")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func scope(_ context: MovieFeedbackContext) -> some View {
        let name = users.users.first { $0.id == context.scope.memberID }?.name
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let groupName = movies.currentGroupName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let group = context.scope.groupID == nil ? "Lokale Sammlung" : (groupName.isEmpty ? "Aktuelle Gruppe" : groupName)
        let profile = name.isEmpty ? "Gewähltes Profil" : name
        return VStack(alignment: .leading, spacing: display.metrics.cardInnerSpacing) {
            Text(verbatim: "\(profile) · \(group)").font(.headline).foregroundStyle(theme.text)
            Text("Die Ausblendungen gelten nur für dieses Profil in dieser Gruppe auf diesem Gerät. Sie betreffen „Für euch“ und „Für dich“ samt Abwechslung sowie „Mehr wie dieser Film“. Du kannst diese Filme weiter suchen und aufnehmen.")
                .font(.subheadline)
                .foregroundStyle(theme.metadata)
            Text("Nach dem Einblenden kann der Film wieder vorgeschlagen werden, wenn er zur Auswahl passt.")
                .font(.footnote)
                .foregroundStyle(theme.metadata)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private func status(_ list: SettingsHiddenRecommendations) -> some View {
        if list.state.isLoading {
            ProgressView("Ausblendungen werden geladen")
        } else if list.state.isWriting {
            ProgressView("Änderung wird gespeichert")
        } else if let error = list.state.error {
            Text(error.localizedDescription)
                .foregroundStyle(theme.text)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("settings.hiddenRecommendations.error")
            Button {
                Task { await list.reload(in: feedback) }
            } label: {
                Label("Liste erneut laden", systemImage: "arrow.clockwise")
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .appearanceSecondaryAction(display)
            .accessibilityIdentifier("settings.hiddenRecommendations.retry")
            .recommendationFootprint(.settingsRetry)
        }
    }

    private func row(_ entry: MovieFeedbackEntry, in list: SettingsHiddenRecommendations) -> some View {
        let title = SettingsHiddenRecommendations.title(for: entry)
        let failed = list.isRetry(retry, for: entry)
        return VStack(alignment: .leading, spacing: display.metrics.cardInnerSpacing) {
            Text(verbatim: title)
                .foregroundStyle(theme.text)
                .font(.headline)
                .fixedSize(horizontal: false, vertical: true)
                .recommendationFootprint(.settingsTitle)
            if display.showMovieYearInLists, let year = entry.year {
                Text(verbatim: String(year)).foregroundStyle(theme.metadata)
            }
            if failed {
                Text("Das Einblenden konnte nicht bestätigt werden.")
                    .foregroundStyle(theme.text)
                    .font(.subheadline)
            }
            Button {
                Task { retry = await list.restore(entry, in: feedback) }
            } label: {
                Label(failed ? "Erneut versuchen" : "Wieder einblenden", systemImage: "eye")
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .appearanceSecondaryAction(display)
            .disabled(!list.canRestore)
            .accessibilityLabel(Text(verbatim: failed
                ? "\(title) wieder einblenden, erneut versuchen" : "\(title) wieder einblenden"))
            .accessibilityIdentifier("settings.hiddenRecommendations.restore.\(entry.movieID)")
            .recommendationFootprint(.restore)
        }
        .accessibilityElement(children: .contain)
    }
}

#if DEBUG && targetEnvironment(simulator)
extension SettingsHiddenRecommendationsView {
    init(probingRetry retry: SettingsHiddenRecommendations.Retry) {
        self.init()
        _retry = State(initialValue: retry)
    }
}
#endif

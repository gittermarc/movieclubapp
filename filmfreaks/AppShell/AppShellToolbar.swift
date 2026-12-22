internal import SwiftUI

struct AppShellToolbar: ToolbarContent {
    let onPresentation: (AppShellPresentation) -> Void
    var showsSearchButton = true
    @Environment(\.appNavigation) private var navigate

    var body: some ToolbarContent {
        if showsSearchButton {
            ToolbarItem(id: "shell.global.search", placement: .topBarTrailing) {
                Button { navigate(.discover(focusSearch: true)) } label: {
                    AppShellToolbarIcon(name: "magnifyingglass")
                }
                .accessibilityLabel("Film suchen")
                .accessibilityIdentifier("shell.global.search")
            }
        }
        ToolbarItem(id: "shell.global.menu", placement: .topBarTrailing) {
            Menu {
                if !showsSearchButton {
                    Button { navigate(.discover(focusSearch: true)) } label: {
                        Label("Film suchen", systemImage: "magnifyingglass")
                    }
                    .accessibilityIdentifier("shell.global.search")
                    Divider()
                }
                Button { onPresentation(.groups) } label: { Label("Gruppen", systemImage: "person.3.sequence") }
                    .accessibilityIdentifier("shell.global.groups")
                Button { onPresentation(.users) } label: { Label("Mitglieder & Profil", systemImage: "person.3") }
                    .accessibilityIdentifier("shell.global.members")
                Button { navigate(.activity) } label: { Label("Aktivität", systemImage: "sparkles") }
                    .accessibilityIdentifier("shell.global.activity")
                Divider()
                Button { navigate(.calendar) } label: { Label("Kalender", systemImage: "calendar") }
                    .accessibilityIdentifier("shell.global.calendar")
                Button { navigate(.roulette) } label: { Label("Roulette", systemImage: "dice") }
                    .accessibilityIdentifier("shell.global.roulette")
                Button { navigate(.polls) } label: { Label("Abstimmungen", systemImage: "checklist") }
                    .accessibilityIdentifier("shell.global.polls")
                Button { navigate(.statistics(.overview)) } label: { Label("Statistikübersicht", systemImage: "chart.bar") }
                    .accessibilityIdentifier("shell.global.stats")
                Button { navigate(.statistics(.tasteDynamics)) } label: { Label("Geschmack & Dynamik", systemImage: "person.2.wave.2") }
                    .accessibilityIdentifier("shell.global.taste")
                Button { navigate(.statistics(.timeline)) } label: { Label("Timeline", systemImage: "rectangle.stack") }
                    .accessibilityIdentifier("shell.global.timeline")
                Button { navigate(.statistics(.goals)) } label: { Label("Ziele", systemImage: "target") }
                    .accessibilityIdentifier("shell.global.goals")
                Divider()
                Button { onPresentation(.quickStart) } label: { Label("Quickstart", systemImage: "hand.wave") }
            } label: { AppShellToolbarIcon(name: "ellipsis.circle") }
            .accessibilityLabel("Mehr")
            .accessibilityIdentifier("shell.global.menu")
        }
    }
}

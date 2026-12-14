#if DEBUG
internal import SwiftUI

struct AppShellUITestMovieNightControls: View {
    let clock: AppShellUITestMovieNightClock
    let refresh: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            Button("Beginn") { advance(to: clock.start) }
                .accessibilityIdentifier("shell.fixture.night.start")
            Button("Mitternacht") {
                advance(to: clock.calendar.dateInterval(of: .day, for: clock.start)?.end ?? clock.end)
            }
            .accessibilityIdentifier("shell.fixture.night.midnight")
            Button("Fokusende") { advance(to: clock.end) }
                .accessibilityIdentifier("shell.fixture.night.end")
        }
        .font(.system(size: 8))
        .buttonStyle(.bordered)
        .controlSize(.mini)
    }

    private func advance(to date: Date) {
        clock.now = date
        refresh()
    }
}

struct AppShellUITestMovieNightEnvironment: ViewModifier {
    let clock: AppShellUITestMovieNightClock?

    @ViewBuilder
    func body(content: Content) -> some View {
        if let clock {
            content.environment(\.calendar, clock.calendar).environment(\.timeZone, clock.calendar.timeZone)
        } else {
            content
        }
    }
}
#endif

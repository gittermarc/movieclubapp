#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI

/// The harness drives the same owner the visible destination acquires.
/// It mounts the destination only after the explicit first open.
@MainActor
struct YearReviewMeasurementRoot: View {
    @StateObject private var session = YearReviewMeasurementSession()

    var body: some View {
        VStack(spacing: 4) {
            Text(verbatim: session.phase)
                .accessibilityIdentifier("review.measure.phase")
            if !session.problem.isEmpty {
                Text(verbatim: session.problem)
                    .accessibilityIdentifier("review.measure.error")
            } else if !session.report.isEmpty {
                Text("Messdaten bereit")
                    .accessibilityLabel(Text(verbatim: session.report))
                    .accessibilityIdentifier("review.measure.metrics")
            } else if let action = session.next {
                Button("Nächster Messschritt") { session.advance(action) }
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("review.measure." + action)
            }
            if session.mounted, let run = session.run {
                YearInReviewDestination(opening: run.opening, clock: run.clock)
                    .environment(\.yearInReviewImageClient, .empty)
                    .environmentObject(run.movies)
                    .environmentObject(run.users)
                    .environmentObject(run.settings)
                    .environment(\.calendar, run.calendar)
                    .environment(\.timeZone, run.calendar.timeZone)
                    .defaultAppStorage(run.resources.defaults)
            }
        }
        .environment(\.locale, Locale(identifier: "de_DE"))
        .environment(\.dynamicTypeSize, .large)
        .task { session.start() }
    }
}
#endif

import Foundation
internal import SwiftUI

struct MovieNightPollFinalizationSnapshotView: View {
    @MovieNightTheme private var theme
    let plan: MovieNightPollFinalizationPlan
    let times: MovieNightPollTimes

    var body: some View {
        let requested = times.timestamp(plan.requestedAt)
        VStack(alignment: .leading, spacing: 12) {
            Text("Festgehaltener Stimmenstand vom \(requested.text). Später eingegangene Stimmen verändern diese Auswertung nicht.")
                .font(.callout).foregroundStyle(theme.metadata)
                .accessibilityLabel("Festgehaltener Stimmenstand vom \(requested.accessibilityLabel). Später eingegangene Stimmen verändern diese Auswertung nicht.")
            ForEach(plan.evaluation?.options ?? [], id: \.option.id) { count in
                VStack(alignment: .leading, spacing: 4) {
                    MovieNightPollTimeText(time: times.label(for: count.option)).font(.subheadline.bold())
                    Text(MovieNightPollComparison.summary(count)).font(.callout)
                    Text(count.isTied ? "Rang \(count.rank) · Gleichstand" : "Rang \(count.rank)")
                        .font(.caption).foregroundStyle(theme.metadata)
                    if count.option.id == plan.selectedOptionID {
                        Label("Ausdrücklich ausgewählter Termin", systemImage: "checkmark.circle.fill").font(.callout)
                            .foregroundStyle(theme.palette?.accent ?? .primary)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        .accessibilityIdentifier("movieNight.poll.finalize.snapshot")
    }
}

import Foundation
internal import SwiftUI

struct MovieNightPollFinalizationSnapshotView: View {
    let plan: MovieNightPollFinalizationPlan

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Festgehaltener Stimmenstand vom \(plan.requestedAt.formatted(date: .abbreviated, time: .shortened)). Später eingegangene Stimmen verändern diese Auswertung nicht.")
                .font(.callout).foregroundStyle(.secondary)
            ForEach(plan.evaluation?.options ?? [], id: \.option.id) { count in
                VStack(alignment: .leading, spacing: 4) {
                    Text(MovieNightPollComparison.dateLabel(count.option)).font(.subheadline.bold())
                    Text(MovieNightPollComparison.summary(count)).font(.callout)
                    Text(count.isTied ? "Rang \(count.rank) · Gleichstand" : "Rang \(count.rank)")
                        .font(.caption).foregroundStyle(.secondary)
                    if count.option.id == plan.selectedOptionID {
                        Label("Ausdrücklich ausgewählter Termin", systemImage: "checkmark.circle.fill").font(.callout)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        .accessibilityIdentifier("movieNight.poll.finalize.snapshot")
    }
}

import Foundation
internal import SwiftUI

struct MovieNightPollTimeFeedback: View {
    @EnvironmentObject private var display: DisplaySettings
    let issue: MovieNightPollDayIssue
    let zone: TimeZone
    let selection: MovieNightPollTimeOccurrence?
    let choose: (MovieNightPollTimeOccurrence) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(issue.localizedDescription)
                .font(.callout.weight(.semibold))
                .accessibilityIdentifier("movieNight.poll.time.issue")
            if issue.candidates.count == 2, let first = issue.candidates.first, let last = issue.candidates.last {
                let minutes = Int(last.timeIntervalSince(first) / 60)
                Text("Die Uhr wird um \(minutes) Minuten zurückgestellt.").font(.callout)
                occurrence(.first, date: first)
                occurrence(.last, date: last)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(display.metrics.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .movieNightInsetSurface()
    }

    private func occurrence(_ value: MovieNightPollTimeOccurrence, date: Date) -> some View {
        let offset = MovieNightPollTimeLabel.offset(for: date, in: zone)
        let moment = value == .first ? "vor der Umstellung" : "nach der Umstellung"
        let title = "\(value.title) · \(moment) (\(offset))"
        let selected = selection == value
        return Button { choose(value) } label: {
            Label(title, systemImage: selected ? "checkmark.circle.fill" : "circle")
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
        }
        .movieNightChoiceButton(selected, standardTint: display.tintColor)
        .accessibilityLabel("\(issue.day.stamp), \(issue.time.text) Uhr, \(title)")
        .accessibilityIdentifier("movieNight.poll.time.occurrence." + value.rawValue)
    }
}

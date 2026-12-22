import Foundation
internal import SwiftUI

/// Only accepted ballots enter this subview. Draft choices are held by the
/// answer controls and cannot change these counts or the disclosure contents.
struct MovieNightPollSavedDisclosure: View {
    let comparison: MovieNightPollComparison
    let option: MovieNightPollDateOption
    let time: MovieNightPollTimeLabel
    @Binding var isExpanded: Bool
    let tracksPosition: Bool
    var forDecision = false
    private var totalsID: String { forDecision ? "movieNight.poll.finalize.names." : "movieNight.poll.counts." }
    private var memberID: String { forDecision ? "movieNight.poll.finalize.member." : "movieNight.poll.member." }
    @MovieNightTheme private var theme

    var body: some View {
        if let count = comparison.counts[option.id] {
            let totals = MovieNightPollComparison.savedTotals(count)
            Button {
                isExpanded.toggle()
            } label: {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 3) {
                        if !forDecision {
                            Text("Gespeichert").font(.caption.weight(.medium)).foregroundStyle(theme.metadata)
                        }
                        Text(totals).font(.subheadline).monospacedDigit().foregroundStyle(theme.text)
                    }
                    .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .foregroundStyle(theme.accent).accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Gespeicherte Antworten für \(time.accessibilityLabel)")
            .accessibilityValue(totals)
            .accessibilityHint(isExpanded ? "Namen ausblenden" : (forDecision ? "Namen anzeigen" : "Namen und Rang anzeigen"))
            .accessibilityIdentifier(totalsID + option.id.uuidString)
            .background {
                if tracksPosition { Color.clear.movieNightAnswerCenter(option.id) }
            }
            if isExpanded {
                VStack(alignment: .leading, spacing: 8) {
                    if !forDecision {
                        Text(count.isTied ? "Rang \(count.rank) · Gleichstand" : "Rang \(count.rank)")
                            .font(.subheadline.bold()).foregroundStyle(theme.metadata)
                    }
                    ForEach(comparison.members) { member in
                        row(member)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12).movieNightInsetSurface()
            }
        } else {
            Text("Gespeicherte Antworten sind gerade nicht auswertbar.")
                .font(.callout).foregroundStyle(theme.metadata)
        }
    }

    private func row(_ member: User) -> some View {
        let name = comparison.displayName(member)
        let decision = comparison.savedLabel(memberID: member.id, optionID: option.id)
        return ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(name).fontWeight(.medium).fixedSize()
                Spacer(minLength: 0)
                Text(decision).foregroundStyle(theme.metadata).fixedSize()
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(name).fontWeight(.medium)
                Text(decision).foregroundStyle(theme.metadata)
            }
        }
        .font(.callout).fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name), \(time.accessibilityLabel)")
        .accessibilityValue(decision)
        .accessibilityIdentifier(memberID + option.id.uuidString + "." + member.id.uuidString)
    }
}

import Foundation
internal import SwiftUI

struct MovieNightPollAnswerCard: View {
    let option: MovieNightPollDateOption
    let time: MovieNightPollTimeLabel
    let isPast: Bool
    let selection: MovieNightPollDecision?
    let showsAnswers: Bool
    let canEdit: Bool
    let comparison: MovieNightPollComparison?
    @Binding var expanded: Bool
    let choose: (MovieNightPollDecision?) -> Void

    @MovieNightTheme private var theme
    @EnvironmentObject private var display: DisplaySettings
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            if let secondary = time.secondary {
                Text(secondary).font(.callout).foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityHidden(true)
            }
            if isPast {
                Text("Inzwischen vergangen").font(.subheadline.bold()).foregroundStyle(theme.metadata)
                    .accessibilityIdentifier("movieNight.poll.past." + option.id.uuidString)
            }
            if showsAnswers {
                choices.disabled(!canEdit).movieNightAnswerCenter(option.id)
            }
            if let comparison {
                MovieNightPollSavedDisclosure(comparison: comparison, option: option, time: time,
                    isExpanded: $expanded, tracksPosition: !showsAnswers)
            } else {
                Text("Der gespeicherte Stand ist gerade nicht verfügbar.").font(.callout)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(display.metrics.cardPadding).movieNightCardSurface()
    }

    private var header: some View {
        let layout = textSize >= .xxLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 8))
        return layout {
            MovieNightPollCalendarStamp(time: time)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .ignore)
                .accessibilityAddTraits([.isHeader, .isStaticText])
                .accessibilityLabel(showsAnswers ? "Meine Antwort für \(time.accessibilityLabel)" : time.accessibilityLabel)
                .accessibilityValue(showsAnswers ? MovieNightPollComparison.label(selection) : "")
                .accessibilityIdentifier((showsAnswers ? "movieNight.poll.answer." : "movieNight.poll.date.") + option.id.uuidString)
            if showsAnswers {
                if selection == nil {
                    Text("Offen").font(.subheadline).foregroundStyle(theme.metadata)
                        .frame(minHeight: 44).accessibilityHidden(true)
                } else {
                    Button { choose(nil) } label: {
                        Label("Zurücksetzen", systemImage: "arrow.uturn.backward")
                            .font(.footnote.weight(.semibold))
                            .fixedSize(horizontal: false, vertical: true).frame(minHeight: 44)
                    }
                    .buttonStyle(.plain).foregroundStyle(theme.accent)
                    .disabled(!canEdit)
                    .accessibilityLabel("Zurücksetzen für \(time.accessibilityLabel)")
                    .accessibilityHint("Setzt nur diese Antwort auf offen.")
                    .accessibilityIdentifier("movieNight.poll.choice.open." + option.id.uuidString)
                }
            }
        }
    }

    @ViewBuilder private var choices: some View {
        if textSize >= .xxLarge {
            VStack(spacing: 6) { buttons }
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6) { buttons }.frame(minWidth: 284)
                VStack(spacing: 6) { buttons }
            }
        }
    }

    @ViewBuilder private var buttons: some View {
        choice(.yes)
        choice(.maybe)
        choice(.no)
    }

    private func choice(_ decision: MovieNightPollDecision) -> some View {
        let selected = selection == decision
        let title = MovieNightPollComparison.label(decision)
        return Button { choose(decision) } label: {
            HStack(spacing: 3) {
                if selected { Image(systemName: "checkmark").font(.caption.bold()).accessibilityHidden(true) }
                Text(title).font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .movieNightChoiceButton(selected, standardTint: display.tintColor)
        .accessibilityLabel("\(title) für \(time.accessibilityLabel)")
        .accessibilityValue(selected ? "Ausgewählt" : "Nicht ausgewählt")
        .accessibilityIdentifier("movieNight.poll.choice.\(decision.rawValue).\(option.id.uuidString)")
    }
}

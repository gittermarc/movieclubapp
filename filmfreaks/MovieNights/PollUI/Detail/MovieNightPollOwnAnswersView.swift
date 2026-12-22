internal import SwiftUI

struct MovieNightPollOwnAnswersView: View {
    @MovieNightTheme private var theme
    @ObservedObject var model: MovieNightPollBallotModel
    let content: MovieNightDatePollContent

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Meine Antworten").font(.title3.bold()).accessibilityAddTraits(.isHeader)
            Text("Du kannst einzelne Termine beantworten und die übrigen offen lassen. Mit Offen nimmst du die Antwort für diesen Termin zurück. Erst Antworten speichern übernimmt deine Auswahl.")
                .font(.callout).foregroundStyle(theme.metadata)
            ForEach(content.options) { option in
                VStack(alignment: .leading, spacing: 8) {
                    Text(MovieNightPollComparison.dateLabel(option))
                        .font(.headline).fixedSize(horizontal: false, vertical: true)
                    Menu {
                        choice(nil, optionID: option.id)
                        choice(.yes, optionID: option.id)
                        choice(.maybe, optionID: option.id)
                        choice(.no, optionID: option.id)
                    } label: {
                        Label(MovieNightPollComparison.label(model.answers[option.id]), systemImage: "chevron.up.chevron.down")
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.bordered)
                    .disabled(!model.canEdit)
                    .accessibilityLabel("Meine Antwort für \(option.startDate.formatted(date: .complete, time: .shortened))")
                    .accessibilityValue(MovieNightPollComparison.label(model.answers[option.id]))
                    .accessibilityIdentifier("movieNight.poll.answer.\(option.id.uuidString)")
                }
                .padding(14).movieNightCardSurface()
            }
        }
    }

    private func choice(_ decision: MovieNightPollDecision?, optionID: UUID) -> some View {
        Button {
            model.set(decision, for: optionID)
        } label: {
            if model.answers[optionID] == decision {
                Label(MovieNightPollComparison.label(decision), systemImage: "checkmark")
            } else { Text(MovieNightPollComparison.label(decision)) }
        }
        .accessibilityIdentifier("movieNight.poll.choice.\(decision?.rawValue ?? "open")")
    }
}

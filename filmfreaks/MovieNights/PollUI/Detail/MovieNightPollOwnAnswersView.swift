import Foundation
internal import SwiftUI

/// The same chronological rows serve the editor and read-only participants.
/// The optional wide table replaces the cards without replacing the session.
struct MovieNightPollOwnAnswersView: View {
    @ObservedObject var model: MovieNightPollBallotModel
    let content: MovieNightDatePollContent
    let comparison: MovieNightPollComparison?
    let times: MovieNightPollTimes
    let showsAnswers: Bool
    var onEdit: (UUID) -> Void = { _ in }
    @EnvironmentObject private var display: DisplaySettings
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.verticalSizeClass) private var heightClass
    @State private var expanded = Set<UUID>()
    @State private var tableRequested = false
    @State private var wide = false
    @State private var selectionFeedback = false
    @MovieNightTheme private var theme

    var body: some View {
        let options = comparison?.chronologicalOptions ?? MovieNightPollComparison.chronological(content.options)
        let now = model.now()
        let canEdit = showsAnswers && model.canEdit
        let canCompare = wide && sizeClass == .regular && heightClass != .compact
            && !textSize.isAccessibilitySize && comparison?.evaluation != nil
        let table = canCompare && tableRequested
        VStack(alignment: .leading, spacing: display.metrics.cardInnerSpacing) {
            if canCompare {
                Button {
                    tableRequested.toggle()
                } label: {
                    Label(table ? "Zurück zu den Antworten" : "Als Tabelle vergleichen",
                          systemImage: table ? "rectangle.stack" : "tablecells")
                        .frame(minHeight: 44)
                }
                .appearanceSecondaryAction(display)
                .accessibilityIdentifier("movieNight.poll.compare")
            }
            if table, let comparison {
                Text("Gespeicherte Antworten").font(.headline).accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("movieNight.poll.matrix")
                if model.hasChanges {
                    Text("Dein Entwurf bleibt in den Karten erhalten. Die Tabelle zeigt den gespeicherten Stand.")
                        .font(.callout).foregroundStyle(theme.metadata)
                }
                ScrollView(.horizontal) {
                    MovieNightPollMatrix(comparison: comparison, times: times, options: options, now: now)
                        .padding(14).movieNightCardSurface()
                }
                .accessibilityIdentifier("movieNight.poll.matrixScroll")
            } else {
                if canEdit { bulkAction }
                ForEach(options) { option in
                    MovieNightPollAnswerCard(option: option, time: times.label(for: option),
                        isPast: option.startDate <= now, selection: model.answers[option.id],
                        showsAnswers: showsAnswers, canEdit: canEdit, comparison: comparison,
                        expanded: disclosure(option.id)) { decision in
                            if model.set(decision, for: option.id) {
                                onEdit(option.id)
                                selectionFeedback.toggle()
                            }
                        }
                }
            }
            if let comparison { MovieNightPollComparisonNotes(comparison: comparison) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onGeometryChange(for: Bool.self) { $0.size.width >= 668 } action: { wide = $0 }
        .sensoryFeedback(.selection, trigger: selectionFeedback)
    }

    private func disclosure(_ id: UUID) -> Binding<Bool> {
        Binding(get: { expanded.contains(id) }, set: { value in
            if value { expanded.insert(id) }
            else { expanded.remove(id) }
        })
    }

    @ViewBuilder private var bulkAction: some View {
        if model.canUndoOpenDates {
            Button {
                if model.undoOpenDates() { selectionFeedback.toggle() }
            } label: {
                Label("Rückgängig", systemImage: "arrow.uturn.backward")
                    .fixedSize(horizontal: false, vertical: true).frame(minHeight: 44)
            }
            .appearanceSecondaryAction(display)
            .accessibilityHint("Setzt nur die eben gemeinsam beantworteten Termine auf offen.")
            .accessibilityIdentifier("movieNight.poll.undoAllOpen")
        } else if model.canAcceptOpenDates {
            Button {
                if model.acceptOpenDates() { selectionFeedback.toggle() }
            } label: {
                Label("Alle offenen Termine passen", systemImage: "checkmark.circle")
                    .fixedSize(horizontal: false, vertical: true).frame(minHeight: 44)
            }
            .appearanceSecondaryAction(display)
            .accessibilityHint("Wählt Passt nur für noch offene künftige Termine im Entwurf.")
            .accessibilityIdentifier("movieNight.poll.allOpen")
        }
    }
}

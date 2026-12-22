import Foundation
internal import SwiftUI

struct MovieNightPollSelectionView: View {
    @ObservedObject var model: MovieNightPollCreateModel
    @MovieNightTheme private var theme
    let proxy: ScrollViewProxy

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Wann habt ihr Zeit?").font(.title2.bold()).accessibilityAddTraits(.isHeader)
            Text("Tippe auf die Tage, die du vorschlagen möchtest.")
                .font(.callout).foregroundStyle(theme.metadata)
            MovieNightPollCalendarView(month: Binding(get: { model.month }, set: model.browse),
                today: model.today, counts: model.draft.counts,
                issueDay: model.correction?.issue?.day, issue: correctionText,
                onDay: { day in
                    if let id = model.tap(day) { proxy.scrollTo(id, anchor: .top) }
                }, onCorrect: model.correct)
            Text("Startzeit · \(model.draft.sharedTime.text) Uhr")
                .font(.headline).accessibilityAddTraits(.isHeader)
            MovieNightPollTimeChoices(time: model.draft.sharedTime, choose: model.setSharedTime,
                other: model.openSharedTime)
            Text("Einzelzeiten bleiben erhalten. Tippe auf einen Termin, um seine Uhrzeit zu ändern oder eine weitere hinzuzufügen.")
                .font(.footnote).foregroundStyle(theme.metadata)
            selection
        }
        .onChange(of: model.correction?.id) { _, _ in
            if let issue = model.correction?.issue { proxy.scrollTo(issue.day.key, anchor: .center) }
        }
    }

    private var correctionText: String? {
        guard let issue = model.correction?.issue else { return nil }
        return "\(issue.time.text) Uhr. \(issue.reason)"
    }

    private var selection: some View {
        let now = model.now()
        let canEdit = model.canEdit
        let count = model.draft.options.count
        return VStack(alignment: .leading, spacing: 8) {
            ViewThatFits(in: .horizontal) {
                HStack { heading; Spacer(); counter(count) }
                VStack(alignment: .leading, spacing: 4) { heading; counter(count) }
            }
            if count < MovieNightPollLimits.minimumOptions {
                Text(count == 0 ? "Wähle mindestens zwei Termine." : "Wähle noch mindestens einen Termin.")
                    .font(.callout).foregroundStyle(theme.metadata)
            }
            ForEach(model.draft.options) { option in
                MovieNightPollOptionFieldsView(option: option,
                    planningTimeZoneID: model.draft.planningTimeZoneID,
                    expired: canEdit && option.value.startDate <= now,
                    onEdit: { model.openTime(option.id) }, onRemove: { model.remove(option.id) })
                    .id(option.id)
            }
        }
    }

    private var heading: some View {
        Text("Deine Termine").font(.headline).accessibilityAddTraits(.isHeader)
    }

    private func counter(_ count: Int) -> some View {
        Text("\(count) von \(MovieNightPollLimits.maximumOptions) Terminen")
            .font(.subheadline.weight(.semibold)).monospacedDigit()
            .foregroundStyle(theme.accent)
            .accessibilityIdentifier("movieNight.poll.selection.count")
    }
}

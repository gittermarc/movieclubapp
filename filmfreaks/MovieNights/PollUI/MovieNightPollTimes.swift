import Foundation

nonisolated extension MovieNightPollFinalizationPlan {
    var selectedDateOption: MovieNightPollDateOption? {
        evaluation?.options.first(where: { $0.option.id == selectedOptionID })?.option
    }
}

/// One set of labels per displayed snapshot, shared across answers, the
/// comparison matrix and the selection controls. Never key by local hour.
nonisolated struct MovieNightPollTimes: Sendable {
    private let planningTimeZoneID: String?
    private let deviceTimeZone: TimeZone
    private let labels: [MovieNightPollDateOption: MovieNightPollTimeLabel]

    init(content: MovieNightDatePollContent, deviceTimeZone: TimeZone) {
        self.init(options: content.options, planningTimeZoneID: content.planningTimeZoneID,
                  deviceTimeZone: deviceTimeZone)
    }

    init(plan: MovieNightPollFinalizationPlan, deviceTimeZone: TimeZone) {
        // Only the frozen baseline can attest to the original zone. An event,
        // today's mutable poll or the default for new drafts cannot do so.
        let source = try? plan.baseline.dateContent()
        self.init(options: source?.options ?? [], planningTimeZoneID: source?.planningTimeZoneID,
                  deviceTimeZone: deviceTimeZone)
    }

    private init(options: [MovieNightPollDateOption], planningTimeZoneID: String?, deviceTimeZone: TimeZone) {
        self.planningTimeZoneID = planningTimeZoneID
        self.deviceTimeZone = deviceTimeZone
        var values: [MovieNightPollDateOption: MovieNightPollTimeLabel] = [:]
        for option in options {
            values[option] = MovieNightPollTimeLabel(date: option.startDate,
                planningTimeZoneID: planningTimeZoneID, deviceTimeZone: deviceTimeZone)
        }
        labels = values
    }

    func label(for option: MovieNightPollDateOption) -> MovieNightPollTimeLabel {
        labels[option] ?? MovieNightPollTimeLabel(date: option.startDate,
            planningTimeZoneID: nil, deviceTimeZone: deviceTimeZone)
    }

    func timestamp(_ date: Date) -> MovieNightPollTimeLabel {
        MovieNightPollTimeLabel(date: date, planningTimeZoneID: planningTimeZoneID, deviceTimeZone: deviceTimeZone)
    }
}

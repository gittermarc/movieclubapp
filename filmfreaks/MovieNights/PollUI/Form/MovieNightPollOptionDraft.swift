import Foundation

/// Strict text adapter. A repeated hour must be chosen again after changing the input.
nonisolated struct MovieNightPollOptionDraft: Equatable, Sendable, Identifiable {
    let id: UUID
    var dateText: String {
        didSet { if dateText != oldValue { resetResolution() } }
    }
    var timeText: String {
        didSet { if timeText != oldValue { resetResolution() } }
    }
    var occurrence: MovieNightPollTimeOccurrence?

    // At most one calendar lookup per changed row, also for invalid times.
    // The cache belongs to the draft and is independent of the current clock.
    private var preparedZone: String?
    private var preparedTimes: Result<[Date], MovieNightPollError>?

    init(id: UUID = UUID(), dateText: String = "", timeText: String = "",
         occurrence: MovieNightPollTimeOccurrence? = nil) {
        self.id = id
        self.dateText = dateText
        self.timeText = timeText
        self.occurrence = occurrence
    }

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.id == rhs.id && lhs.dateText == rhs.dateText && lhs.timeText == rhs.timeText
            && lhs.occurrence == rhs.occurrence
    }

    mutating func resetResolution() {
        occurrence = nil
        preparedZone = nil
        preparedTimes = nil
    }

    mutating func prepare(in zoneID: String) {
        guard preparedZone != zoneID else { return }
        do { preparedTimes = .success(try localTime().candidates(in: zoneID)) }
        catch let issue as MovieNightPollError { preparedTimes = .failure(issue) }
        catch { preparedTimes = .failure(.unreadable) }
        preparedZone = zoneID
    }

    func candidates(in zoneID: String) throws -> [Date] {
        if preparedZone == zoneID, let preparedTimes { return try preparedTimes.get() }
        return try localTime().candidates(in: zoneID)
    }

    func resolved(in zoneID: String) throws -> MovieNightPollDateOption {
        let date = try MovieNightPollLocalTime.select(candidates(in: zoneID), occurrence: occurrence)
        return try MovieNightPollDateOption(id: id, startDate: date)
    }

    func preview(in zoneID: String, deviceTimeZone: TimeZone = .current) throws -> String {
        try previewLabel(in: zoneID, deviceTimeZone: deviceTimeZone).text
    }

    func previewLabel(in zoneID: String, deviceTimeZone: TimeZone) throws -> MovieNightPollTimeLabel {
        let option = try resolved(in: zoneID)
        return MovieNightPollTimeLabel(date: option.startDate, planningTimeZoneID: zoneID,
            deviceTimeZone: deviceTimeZone)
    }

    private func localTime() throws -> MovieNightPollLocalTime {
        let date = try numbers(dateText, separator: ".", lengths: [2, 2, 4],
            message: "Trage das Datum vollständig als TT.MM.JJJJ ein.")
        let time = try numbers(timeText, separator: ":", lengths: [2, 2],
            message: "Trage die Uhrzeit vollständig als HH:mm ein.")
        return MovieNightPollLocalTime(year: date[2], month: date[1], day: date[0], hour: time[0], minute: time[1])
    }

    private func numbers(_ text: String, separator: Character, lengths: [Int], message: String) throws -> [Int] {
        let pieces = text.split(separator: separator, omittingEmptySubsequences: false)
        guard pieces.count == lengths.count else { throw MovieNightPollError.invalidInput(message) }
        var values: [Int] = []
        for (index, piece) in pieces.enumerated() {
            guard piece.count == lengths[index], piece.utf8.allSatisfy({ $0 >= 48 && $0 <= 57 }),
                  let value = Int(piece) else { throw MovieNightPollError.invalidInput(message) }
            values.append(value)
        }
        return values
    }
}

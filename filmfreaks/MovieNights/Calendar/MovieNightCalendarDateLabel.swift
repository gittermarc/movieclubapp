import Foundation

@MainActor
enum MovieNightCalendarDateLabel {
    private static let formatter = DateFormatter()
    static func full(_ date: Date, calendar: Calendar = .current) -> String {
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.locale = calendar.locale ?? .current
        formatter.dateStyle = .full
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }

    static func day(_ date: Date, eventCount: Int, calendar: Calendar = .current) -> String {
        let count = eventCount == 0 ? "keine Filmabende" : (eventCount == 1 ? "1 Filmabend" : "\(eventCount) Filmabende")
        return "\(full(date, calendar: calendar)), \(count)"
    }
}

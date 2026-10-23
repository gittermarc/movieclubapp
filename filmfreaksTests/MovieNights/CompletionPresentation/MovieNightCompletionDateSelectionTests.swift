import Foundation
import Testing
@testable import filmfreaks

struct MovieNightCompletionDateSelectionTests {
    @Test func changingAMonthClampsItsDayAndKeepsThePlannedTime() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let original = try #require(calendar.date(from: DateComponents(year: 2028, month: 1, day: 31, hour: 20, minute: 15)))
        let february = MovieNightCompletionDateSelection.replacing(.month, with: 2, in: original, calendar: calendar)
        #expect(calendar.component(.month, from: february) == 2)
        #expect(calendar.component(.day, from: february) == 29)
        #expect(calendar.component(.hour, from: february) == 20)
        #expect(calendar.component(.minute, from: february) == 15)
        let nextYear = MovieNightCompletionDateSelection.replacing(.year, with: 2029, in: february, calendar: calendar)
        #expect(calendar.component(.year, from: nextYear) == 2029)
        #expect(calendar.component(.day, from: nextYear) == 28)
    }
}

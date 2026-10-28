import Combine
import Foundation

/// A current personal read right. Persisted opt-in is deliberately not a right
/// to accept a later edit in another group or under another selected profile.
@MainActor
protocol MovieNightReminderAdmission: AnyObject {
    var key: MovieNightReminderKey { get }
    var source: MovieNightCalendarSource { get }
    var isCurrent: Bool { get }
    var retirement: AnyPublisher<Bool, Never> { get }
    func invalidate()
    func matches(_ facts: MovieNightReminderSourceFacts) -> Bool
}

extension MovieNightReminderAdmission {
    var retirement: AnyPublisher<Bool, Never> { Just(false).eraseToAnyPublisher() }
    func invalidate() {}
    func matches(_ facts: MovieNightReminderSourceFacts) -> Bool {
        isCurrent && facts.event == source.event && facts.event.groupId == key.groupID
            && facts.event.id == key.eventID && facts.memberIDs.contains(key.memberID)
            && (try? facts.event.termIdentity()) == source.term
    }
}

/// Reuses PR 1's original read lease without creating a group write permit.
@MainActor
final class MovieNightReminderCalendarAdmission: MovieNightReminderAdmission {
    private let calendar: any MovieNightCalendarReadAdmission
    private let currentFacts: @MainActor () -> MovieNightReminderSourceFacts?

    init(calendar: any MovieNightCalendarReadAdmission,
         currentFacts: @escaping @MainActor () -> MovieNightReminderSourceFacts?) {
        self.calendar = calendar
        self.currentFacts = currentFacts
    }

    var key: MovieNightReminderKey {
        MovieNightReminderKey(groupID: source.event.groupId,
            memberID: calendar.memberID, eventID: source.event.id)
    }
    var source: MovieNightCalendarSource { calendar.source }
    var isCurrent: Bool { calendar.isCurrent }
    var retirement: AnyPublisher<Bool, Never> { calendar.retirement }
    func invalidate() { calendar.invalidate() }

    func matches(_ facts: MovieNightReminderSourceFacts) -> Bool {
        isCurrent && currentFacts() == facts && facts.event == source.event
            && facts.event.groupId == key.groupID && facts.event.id == key.eventID
            && facts.memberIDs.contains(key.memberID)
            && (try? facts.event.termIdentity()) == source.term
    }
}

@MainActor
final class MovieNightReminderWeakLease {
    weak var value: MovieNightReminderReadLease?
    init(_ value: MovieNightReminderReadLease) { self.value = value }
}

extension MovieNightStore {
    func invalidatePersonalReminderLeases() {
        for lease in personalReminderLeases { lease.value?.invalidate() }
        personalReminderLeases.removeAll()
    }
}

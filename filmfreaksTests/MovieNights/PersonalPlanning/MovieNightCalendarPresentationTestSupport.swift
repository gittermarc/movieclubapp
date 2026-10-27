import Combine
import Foundation
import UIKit
@testable import filmfreaks

@MainActor
final class CalendarPresentationAdmission: MovieNightCalendarReadAdmission {
    let source: MovieNightCalendarSource
    let memberID: UUID
    @Published private(set) var retired = false
    var isCurrent: Bool { !retired }
    var retirement: AnyPublisher<Bool, Never> { $retired.eraseToAnyPublisher() }

    init(group: String = "personal-calendar-fixture", memberID: UUID = UUID(), eventID: UUID = UUID()) throws {
        self.memberID = memberID
        let event = MovieNightEvent(id: eventID, groupId: group,
            proposedStart: Date(timeIntervalSince1970: 2_000_000_000),
            createdAt: Date(timeIntervalSince1970: 1_000), updatedAt: Date(timeIntervalSince1970: 1_000),
            proposerUserId: UUID(), proposerName: "Vorschlagendes Mitglied", note: "Snacks mitbringen")
        source = try MovieNightCalendarSource(event: event, groupName: "Testclub")
    }

    func invalidate() { retired = true }

    var key: MovieNightCalendarHistoryKey {
        MovieNightCalendarHistoryKey(groupID: source.event.groupId, memberID: memberID, eventID: source.event.id)
    }
}

@MainActor
final class CalendarPresentationFactoryProbe {
    private(set) var tokens: [UUID] = []
    private(set) var drafts: [MovieNightCalendarDraft] = []
    private var callbacks: [UUID: MovieNightCalendarEditorFactory.Completion] = [:]
    weak var latestSession: CalendarPresentationSession?

    var factory: MovieNightCalendarEditorFactory {
        MovieNightCalendarEditorFactory(make: { [self] draft, token, completion in
            tokens.append(token)
            drafts.append(draft)
            callbacks[token] = completion
            let session = CalendarPresentationSession()
            latestSession = session
            return session
        })
    }

    func report(_ result: MovieNightCalendarEditorResult, for token: UUID, reportedToken: UUID? = nil) {
        callbacks[token]?(reportedToken ?? token, result)
    }
}

@MainActor
final class CalendarPresentationSession: MovieNightCalendarEditorSession {
    func makeViewController() -> UIViewController { UIViewController() }
}

@MainActor
final class CalendarPresentationFailingPersistence: MovieNightCalendarHistoryPersistence {
    enum Failure: Error { case disk }
    func load() throws -> Data? { nil }
    func save(_ data: Data) throws { throw Failure.disk }
}

@MainActor
func calendarPresentationHistory() -> MovieNightCalendarHistoryStore {
    MovieNightCalendarHistoryStore(persistence: MovieNightCalendarMemoryHistoryPersistence())
}

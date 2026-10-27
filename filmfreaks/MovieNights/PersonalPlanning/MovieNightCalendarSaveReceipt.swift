import Foundation

/// This receipt belongs to one external editor, even after its UI rights expire.
/// It may record an actual late save for the original member, never a new profile.
@MainActor
final class MovieNightCalendarSaveReceipt {
    enum Outcome { case saved(historyError: String?), cancelled }
    let token: UUID
    private let source: MovieNightCalendarSource
    private let key: MovieNightCalendarHistoryKey
    private let history: MovieNightCalendarHistoryStore
    private let now: @MainActor () -> Date
    private(set) var completed = false

    init(token: UUID, admission: any MovieNightCalendarReadAdmission,
         history: MovieNightCalendarHistoryStore, now: @escaping @MainActor () -> Date) {
        self.token = token
        source = admission.source
        key = MovieNightCalendarHistoryKey(groupID: source.event.groupId,
            memberID: admission.memberID, eventID: source.event.id)
        self.history = history
        self.now = now
    }

    func complete(token: UUID, result: MovieNightCalendarEditorResult) -> Outcome? {
        guard token == self.token, !completed else { return nil }
        completed = true
        guard result == .saved else { return .cancelled }
        do {
            try history.recordSaved(MovieNightCalendarHistoryRecord(key: key, source: source, savedAt: now()))
            return .saved(historyError: nil)
        } catch {
            return .saved(historyError: error.localizedDescription)
        }
    }
}

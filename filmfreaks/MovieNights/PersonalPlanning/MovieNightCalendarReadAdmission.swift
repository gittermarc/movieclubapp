import Combine
import Foundation

@MainActor
protocol MovieNightCalendarReadAdmission: AnyObject {
    var source: MovieNightCalendarSource { get }
    var memberID: UUID { get }
    var isCurrent: Bool { get }
    var retirement: AnyPublisher<Bool, Never> { get }
    func invalidate()
}

@MainActor
final class MovieNightCalendarWeakLease {
    weak var value: MovieNightCalendarReadLease?
    init(_ value: MovieNightCalendarReadLease) { self.value = value }
}

extension MovieNightStore {
    func invalidatePersonalCalendarLeases() {
        for lease in personalCalendarLeases { lease.value?.invalidate() }
        personalCalendarLeases.removeAll()
    }
}

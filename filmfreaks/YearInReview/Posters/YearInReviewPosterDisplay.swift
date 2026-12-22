import Foundation
internal import SwiftUI

@MainActor
struct YearInReviewPosterDisplay {
    var animateFan = false
    var bitmaps: [UUID: PreparedImageBitmap] = [:]
    var portraits: [Int: PreparedImageBitmap] = [:]
    var hasPortraits = false
    var personIDs: [Int] = []
    var load: (@MainActor () -> Void)?
    var loading = false
    var failed = false

    func image(for film: YearInReviewPosterFilm) -> Image? {
        guard let bitmap = bitmaps[film.id] else { return nil }
        return Image(decorative: bitmap.image, scale: 1, orientation: .up)
    }

    func portrait(for person: YearInReviewPerson) -> Image? {
        guard let bitmap = portraits[person.id] else { return nil }
        return Image(decorative: bitmap.image, scale: 1, orientation: .up)
    }
}

private nonisolated struct YearInReviewPosterModelKey: EnvironmentKey {
    static let defaultValue: YearInReviewModel? = nil
}

private nonisolated struct YearInReviewEntryReelKey: EnvironmentKey {
    static let defaultValue: YearInReviewReel? = nil
}

extension EnvironmentValues {
    var yearInReviewPosterModel: YearInReviewModel? {
        get { self[YearInReviewPosterModelKey.self] }
        set { self[YearInReviewPosterModelKey.self] = newValue }
    }

    var yearInReviewEntryReel: YearInReviewReel? {
        get { self[YearInReviewEntryReelKey.self] }
        set { self[YearInReviewEntryReelKey.self] = newValue }
    }
}

#if DEBUG && targetEnvironment(simulator)
nonisolated enum YearInReviewPosterProbe: Sendable {
    case available, loading, failed
}

private nonisolated struct YearInReviewPosterProbeKey: EnvironmentKey {
    static let defaultValue: YearInReviewPosterProbe? = nil
}

extension EnvironmentValues {
    var yearInReviewPosterProbe: YearInReviewPosterProbe? {
        get { self[YearInReviewPosterProbeKey.self] }
        set { self[YearInReviewPosterProbeKey.self] = newValue }
    }
}
#endif

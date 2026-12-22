import CoreGraphics
import Foundation
internal import SwiftUI

/// Fixed layout roles only. No movie, member, displayed value or PNG data.
nonisolated enum YearInReviewLayoutPart: Hashable, Sendable {
    case viewport, page
    case loading, unavailable, retry
    case club, personal, profile, year, films, empty, openCard
    case personalMonth(Int)
    case storyStart, storyNumbers, storyClose, storyChapters, storyBackToScene
    case storyHeading, storyProgress, storyPrevious, storyNext, storyRestart
    case storyPerspective, storyAllNumbers, storyCard, storyRetryMemory
    case storyChapter(YearInReviewStoryScene), storyScene(YearInReviewStoryScene)
    case storyMontage, storyMonth(Int), storyFilm(Int)
    case storyMonthName
    case storyPagePrevious, storyPageNext, storyPagePosition
    case storyChoice(Int), storyChoiceTitle(Int), storyReveal, storyResult(Int)
    case storyLoadHelp, storyLoad
    case creditRole(YearInReviewCreditRole), creditPerson(Int), creditFilm(Int)
    case selected, previous, filmChange, averageChange
    case option(YearInReviewCardOption)
    case coverHint, previewMotif
    case geometryChoice(String), previewGeometry, previewContent
    case previewAction(String)
    case image, readback, close, previewError, shareError
}

extension View {
    func yearInReviewFootprint(_ part: YearInReviewLayoutPart) -> some View {
        #if DEBUG && targetEnvironment(simulator)
        background { YearInReviewHostingProbe(part: part) }
        #else
        self
        #endif
    }
}

#if DEBUG && targetEnvironment(simulator)
/// The environment passes a stable reference. The callback keeps its actor
/// and Sendable requirements at the single point where it is constructed.
@MainActor
final class YearInReviewGeometrySink {
    typealias Recorder = @MainActor @Sendable (YearInReviewLayoutPart, UUID, CGRect?) -> Void
    private let record: Recorder

    init(_ record: @escaping Recorder) {
        self.record = record
    }

    func callAsFunction(_ part: YearInReviewLayoutPart, _ instance: UUID, _ frame: CGRect?) {
        record(part, instance, frame)
    }
}

private nonisolated struct YearInReviewGeometryKey: EnvironmentKey {
    static let defaultValue: YearInReviewGeometrySink? = nil
}

extension EnvironmentValues {
    var yearInReviewGeometry: YearInReviewGeometrySink? {
        get { self[YearInReviewGeometryKey.self] }
        set { self[YearInReviewGeometryKey.self] = newValue }
    }
}

/// No geometry reader outside the injected hosting test. Measuring a
/// background keeps the offered layout, hit testing and VoiceOver intact.
private struct YearInReviewHostingProbe: View {
    let part: YearInReviewLayoutPart
    @Environment(\.yearInReviewGeometry) private var sink

    var body: some View {
        if let sink {
            YearInReviewMeasuredPart(part: part, sink: sink)
        }
    }
}

/// Two simultaneously mounted controls with the same role must remain
/// distinguishable even if their measured rectangles coincide.
private struct YearInReviewMeasuredPart: View {
    let part: YearInReviewLayoutPart
    let sink: YearInReviewGeometrySink
    @State private var identity = UUID()

    var body: some View {
        let instance = identity
        Color.clear
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
                sink(part, instance, frame)
            }
            .onDisappear { sink(part, instance, nil) }
    }
}
#endif

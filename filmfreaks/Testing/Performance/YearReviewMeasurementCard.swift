#if DEBUG && targetEnvironment(simulator)
import CoreGraphics
import Foundation
internal import SwiftUI

extension YearReviewMeasurementRun {
    func render(_ model: YearInReviewModel) async throws {
        model.configurePreview(meter.renderer)
        model.openCard(generation: model.generation)
        guard let id = model.cardID, let editor = model.cardEditor,
              editor.perspective == .personal, !editor.isAvailable(.genre),
              !editor.isSelected(.average), !editor.isSelected(.title) else { throw Failure.render }
        let controls = model.previewControls(cardID: id)
        controls.generate()
        guard let job = model.previewTask else { throw Failure.render }
        model.requestPreview(cardID: id)
        await job.value
        model.requestPreview(cardID: id)
        guard let result = model.cardPreview.result, model.previewTask == nil,
              result.image.width == 1_080, result.image.height == 1_350,
              result.png.starts(with: [137, 80, 78, 71, 13, 10, 26, 10]),
              result.text == YearInReviewCardText.plainText(for: editor.content),
              let share = model.previewControls(cardID: id).sharing,
              share.ticket.current(in: share.session) === result,
              meter.reading.renderRuns == 1 else { throw Failure.render }
    }

    /// The index-one movie has one text-only contribution by the second
    /// profile. Read and write by UUID using the actual detail editor.
    func correct(_ model: YearInReviewModel) throws {
        let id = PerformanceCollection.movieID(1)
        guard model.cardPreview.result != nil,
              let original = movies.movies.first(where: { $0.id == id }),
              let originalDate = original.watchedDate,
              let corrected = calendar.date(byAdding: .year, value: -1, to: originalDate),
              calendar.component(.year, from: corrected) == 2029,
              original.ratings.count == 1, original.ratings.first?.reviewerId == users.selectedUser?.id
        else { throw Failure.correction }

        let binding = Binding<Movie>(
            get: { [movies] in movies.movies.first { $0.id == id } ?? original },
            set: { [movies] value in
                guard value.id == id, let index = movies.movies.firstIndex(where: { $0.id == id }) else { return }
                movies.movies[index] = value
            }
        )
        let editor = MovieDetailPersonalInfoEditor()
        editor.appear(movie: binding, isBacklog: false, store: movies)
        editor.beginDateSelection(for: editor.target, today: now)
        guard let selection = editor.dateSelection, selection.originalDate == originalDate else {
            throw Failure.correction
        }
        editor.confirmDateSelection(selection, date: corrected)
        guard editor.dateSelection == nil, editor.dateError == nil, binding.wrappedValue.watchedDate == corrected,
              model.cardID == nil, model.cardPreview.result == nil else { throw Failure.correction }
    }

    func checkPersistence() throws {
        resources.persistence.flushPendingWritesForTesting()
        let saved = try resources.persistence.loadMoviesStrict(groupId: movies.currentGroupId)
        guard saved == movies.movies, saved.count == PerformanceCollection.watchedCount(request.count),
              let date = saved.first(where: { $0.id == PerformanceCollection.movieID(1) })?.watchedDate,
              date == calendar.date(from: DateComponents(year: 2029, month: 10, day: 17, hour: 11)) else {
            throw Failure.correction
        }
    }
}
#endif

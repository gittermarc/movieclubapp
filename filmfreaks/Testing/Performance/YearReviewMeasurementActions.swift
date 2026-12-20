#if DEBUG && targetEnvironment(simulator)
import Foundation

extension YearReviewMeasurementRun {
    enum Step: String {
        case club, previous, back = "return", personal, member, card, correction
    }

    /// The small collection has no earlier choice before the mutation.
    var route: [Step] {
        let start: [Step] = small ? [.club] : [.club, .previous, .back]
        return start + [.personal, .member, .card, .correction]
    }

    func perform(_ step: Step) async throws {
        try requireIsolated()
        let key = step.rawValue + "MS"
        guard metrics[key] == nil else { throw Failure.selection }
        if step == .club { try requireCold() }
        let start = Meter.now()
        let model: YearInReviewModel
        if step == .club {
            guard let owner = opening.start(movies: movies, users: users, clock: clock, work: meter.work)
            else { throw Failure.publication }
            model = owner
        } else {
            guard let owner = opening.model else { throw Failure.publication }
            model = owner
        }

        switch step {
        case .club:
            break
        case .previous, .back:
            guard !small else { throw Failure.selection }
            model.select(year: step == .previous ? 2029 : 2030, generation: model.generation)
        case .personal:
            model.select(perspective: .personal, generation: model.generation)
        case .member:
            let previous = model.generation
            users.selectedUser = PerformanceCollection.members[1]
            guard model.generation != previous, model.personal == nil, model.perspective == .club,
                  model.profile?.id == users.selectedUser?.id else { throw Failure.selection }
            model.select(perspective: .personal, generation: model.generation)
        case .card:
            try await render(model)
        case .correction:
            try correct(model)
        }
        if step != .card {
            guard let task = model.task else { throw Failure.publication }
            await task.value
        }
        // Capture at publication. The assertions and optional disk reload below
        // are outside the app interval. XCTest times the visible result separately.
        let elapsed = Meter.elapsed(start)
        guard elapsed > 0 else { throw Failure.configuration }
        try checkPublication(model, after: step)
        try checkReuse(model, after: step)
        if step == .correction { try checkPersistence() }
        metrics[key] = elapsed
    }

    private func checkReuse(_ model: YearInReviewModel, after step: Step) throws {
        let token = model.generation
        let reading = meter.reading
        guard let page = model.snapshot else { throw Failure.publication }
        if small && step == .club {
            guard page.years == [2030] else { throw Failure.selection }
            model.select(year: 2029, generation: token)
        }
        model.start()
        model.select(year: page.report.year, generation: token)
        model.select(perspective: model.perspective, generation: token)
        guard model.generation == token, meter.reading == reading, model.snapshot == page else {
            throw Failure.selection
        }
    }

    func finish() throws -> [String: Double] {
        try requireIsolated()
        guard let model = opening.model else { throw Failure.publication }
        try checkPublication(model, after: .correction)
        let result = meter.reading
        guard result.indexBuilds == 2, result.clubRuns == (small ? 2 : 4),
              result.personalRuns == 3, result.renderRuns == 1, result.sourceCalls == 0,
              route.allSatisfy({ metrics[$0.rawValue + "MS"] != nil }) else { throw Failure.counts }
        metrics["indexBuilds"] = Double(result.indexBuilds)
        metrics["clubRuns"] = Double(result.clubRuns)
        metrics["personalRuns"] = Double(result.personalRuns)
        metrics["renderRuns"] = Double(result.renderRuns)
        metrics["sourceCalls"] = Double(result.sourceCalls)
        return metrics
    }
}
#endif

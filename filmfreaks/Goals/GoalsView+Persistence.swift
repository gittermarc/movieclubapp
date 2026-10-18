//
//  GoalsView+Persistence.swift
//  filmfreaks
//
//  UI-facing bridges for local persistence + CloudKit sync backed by GoalsStore.
//

internal import SwiftUI

extension GoalsView {

    func yearOptions() -> [Int] {
        let calendar = Calendar.current
        let currentYear = calendar.component(.year, from: Date())

        let yearsFromMovies: [Int] = movieStore.movies.compactMap { movie in
            guard let watchedDate = movie.watchedDate else { return nil }
            return calendar.component(.year, from: watchedDate)
        }

        var years = Set<Int>(yearsFromMovies)
        years.formUnion(goalsStore.goalsByYear.keys)
        years.insert(currentYear)
        years.insert(selectedYear)

        return Array(years).sorted(by: >)
    }

    func sortedCustomGoals() -> [ViewingCustomGoal] {
        goalsStore.sortedGoals(activeIn: selectedYear)
    }

    func editGoal(_ goal: ViewingCustomGoal, context: MovieRatingWriteContext) {
        guard goalsStore.isCurrent(context) else { return }
        goalBeingEdited = GoalsPresentation(goal: goal, context: context)
    }

    func syncFromCloud(context: MovieRatingWriteContext) async {
        await goalsStore.syncFromCloud(context: context)
    }
}

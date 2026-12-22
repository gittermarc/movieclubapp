//
//  GoalsCustomGoalsSectionView.swift
//  filmfreaks
//
//  Extracted from GoalsView.customGoalsSection
//

internal import SwiftUI

struct GoalsCustomGoalsSectionView: View {

    let visibleGoals: [ViewingCustomGoal]
    let allGoalsCount: Int
    let selectedYear: Int

    let matchesProvider: (ViewingCustomGoal) -> [Movie]
    let onEdit: (ViewingCustomGoal) -> Void
    let onDelete: (ViewingCustomGoal) -> Void
    let onShowDetail: (ViewingCustomGoal) -> Void

    private var otherYearsCount: Int {
        max(0, allGoalsCount - visibleGoals.count)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            GoalCountHeader(count: visibleGoals.count)

            if visibleGoals.isEmpty {
                GoalsEmptyStateView(selectedYear: selectedYear, otherYearsCount: otherYearsCount)
            } else {
                VStack(spacing: 12) {
                    ForEach(visibleGoals) { goal in
                        GoalsCustomGoalCardView(
                            goal: goal,
                            selectedYear: selectedYear,
                            matches: matchesProvider(goal),
                            onEdit: onEdit,
                            onDelete: onDelete,
                            onShowDetail: onShowDetail
                        )
                    }
                }
            }
        }
    }
}

/// Keep the theme read outside the list that resolves matching movies.
private struct GoalCountHeader: View {
    let count: Int
    @MovieDetailTheme private var theme

    var body: some View {
        HStack {
            Text("Custom Goals")
                .font(.headline)
                .foregroundStyle(theme.text)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
            Text("\(count)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(theme.palette?.accent ?? .primary)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(theme.palette?.softAccent ?? Color.gray.opacity(0.12), in: Capsule())
        }
    }
}

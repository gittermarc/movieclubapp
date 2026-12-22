//
//  GoalsCustomGoalCardView.swift
//  filmfreaks
//
//  Extracted from GoalsView.customGoalCard(_:)
//

internal import SwiftUI

struct GoalsCustomGoalCardView: View {

    @EnvironmentObject var displaySettings: DisplaySettings
    @MovieDetailTheme private var theme
    @Environment(\.dynamicTypeSize) private var size

    let goal: ViewingCustomGoal
    let selectedYear: Int
    let matches: [Movie]

    let onEdit: (ViewingCustomGoal) -> Void
    let onDelete: (ViewingCustomGoal) -> Void
    let onShowDetail: (ViewingCustomGoal) -> Void

    private var progress: Double {
        guard goal.target > 0 else { return 0 }
        return min(1.0, Double(matches.count) / Double(goal.target))
    }

    var body: some View {
        GoalCardContainer {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 10) {
                    GoalLeadingBadgeView(goal: goal)

                    if !size.isAccessibilitySize { information }

                    Spacer(minLength: 0)

                    Menu {
                        Button {
                            onEdit(goal)
                        } label: {
                            Label("Bearbeiten", systemImage: "pencil")
                        }

                        Button(role: .destructive) {
                            onDelete(goal)
                        } label: {
                            Label("Löschen", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .foregroundStyle(theme.palette?.accent ?? .secondary)
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Aktionen für \(goal.title)")
                }

                if size.isAccessibilitySize { information }
                GoalProgressView(value: progress, explicitTarget: true)

                if !matches.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(matches.prefix(18)) { m in
                                GoalMoviePosterNavTile(movie: m)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                } else {
                    Text(verbatim: "Noch keine passenden Filme in \(selectedYear).")
                        .font(.caption)
                        .foregroundStyle(theme.metadata)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Button {
                    onShowDetail(goal)
                } label: {
                    HStack {
                        Image(systemName: "list.bullet")
                        Text("Passende Filme anzeigen")
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(theme.palette?.accent ?? .primary)
                    .background(theme.palette?.softAccent ?? displaySettings.tint(0.14), in: actionShape)
                    .overlay {
                        if let palette = theme.palette {
                            actionShape.strokeBorder(palette.controlOutline,
                                lineWidth: palette.accessibility.increasedContrast ? 2 : 1)
                                .allowsHitTesting(false)
                        }
                    }
                    .contentShape(actionShape)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var actionShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: theme.palette == nil ? 12 : displaySettings.pillCornerRadius)
    }

    private var information: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(goal.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(theme.text)
            Text(goal.validityLabel)
                .font(.caption2)
                .foregroundStyle(theme.metadata)
            Text("\(matches.count) / \(goal.target)")
                .font(.caption)
                .foregroundStyle(theme.metadata)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

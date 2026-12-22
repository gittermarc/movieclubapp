internal import SwiftUI

struct ClubHomeYearlySummaryView: View {
    let goal: ClubHomeYearlyGoal
    let undatedMovieCount: Int
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @EnvironmentObject private var displaySettings: DisplaySettings
    @ScaledMetric(relativeTo: .body) private var scaledRingSize: CGFloat = 82

    // Keep room for the card margins at the largest text sizes. The full count
    // and goal remain in the naturally wrapping summary beside or below the ring.
    private var ringSize: CGFloat { min(scaledRingSize, 180) }
    @ClubHomeTheme private var colors

    var body: some View {
        layout {
            ring.accessibilityHidden(true)
            VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                Text(goal.watchedCount == 1
                     ? "1 Film im Jahr \(String(goal.year))" : "\(goal.watchedCount) Filme im Jahr \(String(goal.year))")
                    .font(.headline)
                    .accessibilityIdentifier("shell.club.year-count")
                if !goal.isAvailable {
                    Text("Das Jahresziel deiner aktuellen Gruppe wird vorbereitet.")
                        .font(.subheadline).foregroundStyle(colors.details)
                        .accessibilityIdentifier("shell.club.goal-preparing")
                } else if goal.isSuggestedDefault, goal.target > 0 {
                    Text("Zielvorschlag: \(goal.target) Filme. Legt euer eigenes Jahresziel in der Statistik fest.")
                        .font(.subheadline).foregroundStyle(colors.details)
                        .accessibilityIdentifier("shell.club.goal-suggested")
                } else if goal.hasExplicitTarget {
                    Text(goal.target == 1
                         ? "\(goal.watchedCount) von 1 Film – euer gesetztes Jahresziel"
                         : "\(goal.watchedCount) von \(goal.target) Filmen – euer gesetztes Jahresziel")
                        .font(.subheadline).foregroundStyle(colors.details)
                        .accessibilityIdentifier("shell.club.goal-explicit")
                } else {
                    Text("Für dieses Jahr ist kein gültiges Jahresziel verfügbar. Prüft euer Ziel in der Statistik.")
                        .font(.subheadline).foregroundStyle(colors.details)
                        .accessibilityIdentifier("shell.club.goal-invalid")
                }
                if undatedMovieCount > 0 {
                    Text(undatedMovieCount == 1
                         ? "Ein Film ohne Sehdatum ist nicht zugeordnet."
                         : "\(undatedMovieCount) Filme ohne Sehdatum sind nicht zugeordnet.")
                        .font(.caption).foregroundStyle(colors.details)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var ring: some View {
        ZStack {
            Circle().stroke(colors.palette?.softAccent ?? Color.primary.opacity(0.08), lineWidth: 6)
            if goal.hasExplicitTarget {
                Circle().trim(from: 0, to: CGFloat(goal.progress))
                    .stroke(colors.accent, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            VStack(spacing: 0) {
                Text("\(goal.watchedCount)").font(.title2.bold()).minimumScaleFactor(0.6).lineLimit(1)
                Text(goal.watchedCount == 1 ? "Film" : "Filme").font(.caption2).foregroundStyle(colors.details)
            }
            .padding(8)
        }
        .frame(width: ringSize, height: ringSize)
        .padding(3)
    }

    private var layout: AnyLayout {
        if dynamicTypeSize.isAccessibilitySize {
            return AnyLayout(VStackLayout(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing))
        }
        return AnyLayout(HStackLayout(alignment: .center, spacing: displaySettings.metrics.rowHStackSpacing))
    }
}

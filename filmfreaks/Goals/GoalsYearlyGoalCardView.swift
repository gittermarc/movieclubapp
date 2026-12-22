//
//  GoalsYearlyGoalCardView.swift
//  filmfreaks
//
//  Extracted from GoalsView.yearlyGoalCard
//

internal import SwiftUI

struct GoalsYearlyGoalCardView: View {

    @MovieDetailTheme private var theme
    @Environment(\.dynamicTypeSize) private var size
    @Binding var selectedYear: Int

    let yearOptions: [Int]
    let moviesInSelectedYear: [Movie]
    let yearlyTarget: Int
    let onSetYearlyTarget: (Int) -> Void
    let yearlyProgress: Double
    let hasExplicitTarget: Bool

    private var row: AnyLayout {
        size.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout(spacing: 8))
    }

    var body: some View {
        GoalCardContainer {
            VStack(alignment: .leading, spacing: 12) {
                row {
                    Text(verbatim: "Jahresziel \(selectedYear)")
                        .font(.headline)
                        .foregroundStyle(theme.text)
                        .fixedSize(horizontal: false, vertical: true)

                    if !size.isAccessibilitySize { Spacer(minLength: 0) }

                    Menu {
                        Button("Dieses Jahr") {
                            selectedYear = Calendar.current.component(.year, from: Date())
                        }
                        Divider()
                        ForEach(yearOptions, id: \.self) { y in
                            Button { selectedYear = y } label: { Text(verbatim: "\(y)") }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Text(verbatim: "\(selectedYear)")
                                .font(.subheadline.weight(.semibold))
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.caption2)
                                .foregroundStyle(theme.palette?.accent ?? .secondary)
                                .accessibilityHidden(true)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(theme.palette?.softAccent ?? Color.gray.opacity(0.12), in: Capsule())
                        .overlay {
                            if let palette = theme.palette {
                                Capsule().strokeBorder(palette.controlOutline,
                                    lineWidth: palette.accessibility.increasedContrast ? 2 : 1)
                                    .allowsHitTesting(false)
                            }
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Jahr auswählen")
                    .accessibilityValue(Text(verbatim: "\(selectedYear)"))
                }

                VStack(alignment: .leading, spacing: 8) {
                    row {
                        Text("\(moviesInSelectedYear.count) / \(yearlyTarget) Filme")
                            .font(.subheadline)
                            .foregroundStyle(theme.metadata)
                            .fixedSize(horizontal: false, vertical: true)

                        if !size.isAccessibilitySize { Spacer(minLength: 0) }

                        Stepper(
                            value: Binding(
                                get: { yearlyTarget },
                                set: { newValue in
                                    onSetYearlyTarget(newValue)
                                }
                            ),
                            in: 1...500,
                            step: 1
                        ) {
                            EmptyView()
                        }
                        .labelsHidden()
                        .accessibilityLabel("Jahresziel in Filmen")
                        .accessibilityValue("\(yearlyTarget)")
                    }

                    GoalProgressView(value: yearlyProgress, explicitTarget: hasExplicitTarget)
                }

                if !moviesInSelectedYear.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(moviesInSelectedYear.prefix(30)) { m in
                                GoalMoviePosterNavTile(movie: m)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                } else {
                    Text(verbatim: "Noch keine Filme in \(selectedYear) markiert.")
                        .font(.subheadline)
                        .foregroundStyle(theme.metadata)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

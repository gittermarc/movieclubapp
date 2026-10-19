//
//  StatsView+Cards.Filter.swift
//  filmfreaks
//
//  Filter card for StatsView.
//

internal import SwiftUI

extension StatsView {

    var filterCard: some View {
        let context = movieStore.ratingWriteContext
        return StatsDashboardCard(title: "Filter", systemImage: "line.3.horizontal.decrease.circle") {
            VStack(alignment: .leading, spacing: 12) {

                if let groupName = movieStore.currentGroupName {
                    Text("Statistiken für „\(groupName)“")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text("Statistiken für deine aktuelle Gruppe")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Zeitraum")
                        .font(.subheadline.weight(.semibold))

                    StatsWrappingLayout(spacing: displaySettings.metrics.chipContentSpacing, direction: layoutDirection) {
                        ForEach(StatsTimeRange.allCases) { range in
                            let isSelected = (range == selectedRange)

                            Button { selectedRange = range } label: {
                                Text(range.rawValue)
                                    .font(.caption)
                                    .padding(.horizontal, displaySettings.metrics.chipHorizontalPadding)
                                    .padding(.vertical, displaySettings.metrics.chipVerticalPadding)
                                    .frame(minHeight: 44)
                                    .background(
                                        RoundedRectangle(cornerRadius: 999)
                                            .fill(isSelected ? Color.accentColor.opacity(0.18) : Color.gray.opacity(0.12))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 999)
                                            .strokeBorder(isSelected ? Color.accentColor : Color.clear, lineWidth: 1)
                                    )
                                    .foregroundStyle(isSelected ? Color.accentColor : Color.primary)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("stats.range.\(range.id)")
                            .accessibilityValue(isSelected ? "Ausgewählt" : "")
                            .accessibilityAddTraits(isSelected ? .isSelected : [])
                        }
                    }
                }

                VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                    Text("Ort")
                        .font(.subheadline.weight(.semibold))

                    Menu {
                        Button {
                            guard movieStore.ratingWriteContext == context else { return }
                            selectedLocationFilter = nil
                        } label: {
                            Label("Alle Orte", systemImage: currentLocationFilter == nil ? "checkmark" : "")
                        }

                        Divider()

                        ForEach(availableLocations, id: \.self) { loc in
                            Button {
                                guard movieStore.ratingWriteContext == context,
                                      availableLocations.contains(loc) else { return }
                                selectedLocationFilter = loc
                            } label: {
                                Label(loc, systemImage: currentLocationFilter == loc ? "checkmark" : "")
                            }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Text(currentLocationFilter ?? "Alle Orte")
                                .font(.caption)
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, displaySettings.metrics.chipHorizontalPadding)
                        .padding(.vertical, displaySettings.metrics.chipVerticalPadding)
                        .frame(minHeight: 44)
                        .background(Color.gray.opacity(0.12))
                        .clipShape(Capsule())
                    }
                    .accessibilityIdentifier("stats.filter.location")
                }
            }
        }
    }
}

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
                        .foregroundStyle(statsTheme.metadata)
                } else {
                    Text("Statistiken für deine aktuelle Gruppe")
                        .font(.caption)
                        .foregroundStyle(statsTheme.metadata)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Zeitraum")
                        .font(.subheadline.weight(.semibold))

                    StatsWrappingLayout(spacing: displaySettings.metrics.chipContentSpacing, direction: layoutDirection) {
                        ForEach(StatsTimeRange.allCases) { range in
                            let isSelected = (range == selectedRange)
                            let colors = statsTheme.range(selected: isSelected)
                            let shape = Capsule()

                            Button { selectedRange = range } label: {
                                HStack(spacing: 4) {
                                    if statsTheme.palette != nil {
                                        Image(systemName: "checkmark")
                                            .opacity(isSelected ? 1 : 0)
                                            .accessibilityHidden(true)
                                    }
                                    Text(range.rawValue)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                .font(.caption)
                                .padding(.horizontal, displaySettings.metrics.chipHorizontalPadding)
                                .padding(.vertical, displaySettings.metrics.chipVerticalPadding)
                                .frame(minHeight: 44)
                                .background(colors.fill, in: shape)
                                .overlay {
                                    let border = isSelected ? Color.accentColor : Color.clear
                                    shape.strokeBorder(statsTheme.palette?.controlOutline ?? border,
                                        lineWidth: statsTheme.increased ? 2 : 1)
                                        .allowsHitTesting(false)
                                        .accessibilityHidden(true)
                                }
                                .foregroundStyle(colors.foreground)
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
                            if currentLocationFilter == nil {
                                Label("Alle Orte", systemImage: "checkmark")
                            } else {
                                Text("Alle Orte")
                            }
                        }

                        Divider()

                        ForEach(availableLocations, id: \.self) { loc in
                            Button {
                                guard movieStore.ratingWriteContext == context,
                                      availableLocations.contains(loc) else { return }
                                selectedLocationFilter = loc
                            } label: {
                                if currentLocationFilter == loc {
                                    Label(loc, systemImage: "checkmark")
                                } else {
                                    Text(loc)
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Text(currentLocationFilter ?? "Alle Orte")
                                .font(.caption)
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.caption2)
                                .foregroundStyle(statsTheme.metadata)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, displaySettings.metrics.chipHorizontalPadding)
                        .padding(.vertical, displaySettings.metrics.chipVerticalPadding)
                        .frame(minHeight: 44)
                        .background(statsTheme.palette?.softAccent ?? statsTheme.chip)
                        .clipShape(Capsule())
                        .overlay {
                            if let palette = statsTheme.palette {
                                Capsule().strokeBorder(palette.controlOutline, lineWidth: statsTheme.increased ? 2 : 1)
                                    .allowsHitTesting(false)
                                    .accessibilityHidden(true)
                            }
                        }
                    }
                    .accessibilityIdentifier("stats.filter.location")
                }
            }
        }
    }
}

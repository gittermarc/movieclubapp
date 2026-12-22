internal import SwiftUI

/// This existing card alone observes optional popularity publications.
struct StatsActorsCardView<Row: View>: View {
    @ObservedObject var model: StatsActorsModel
    let inputs: StatsViewModel.Inputs
    let totalMovies: Int
    let collapsedCount: Int
    let expandedCount: Int
    @Binding var showAll: Bool
    @Binding var isExpanded: Bool
    let isShowingDetails: Bool
    let onSelect: (ActorEntry) -> Void
    @ViewBuilder let row: (Int, ActorEntry, Int, Int, Double) -> Row

    @MovieDetailTheme private var theme

    var body: some View {
        let value = model.value(for: inputs)
        StatsDashboardCard(title: "Darsteller", systemImage: "person.2.fill") {
            VStack(alignment: .leading, spacing: 10) {
                StatsActorsStatusView(value: value) { model.applyPendingOrder(for: inputs) }
                if value.actors.isEmpty {
                    Text("Keine Cast-Daten im ausgewählten Zeitraum/Ort.")
                        .font(.subheadline)
                        .foregroundStyle(theme.metadata)
                } else {
                    let top = Array(value.actors.prefix(9))
                    let rest = Array(value.actors.dropFirst(9))
                    let maxCount = max(top.map(\.count).max() ?? 1, 1)
                    let totalLimit = showAll ? expandedCount : collapsedCount
                    let restLimit = max(0, totalLimit - top.count)
                    let displayedRest = Array(rest.prefix(restLimit))

                    Text("Eure Top-Stars")
                        .font(.subheadline)
                        .foregroundStyle(theme.metadata)
                    VStack(spacing: 8) {
                        ForEach(Array(top.enumerated()), id: \.element.id) { index, entry in
                            Button { onSelect(entry) } label: {
                                row(index + 1, entry, max(totalMovies, 1), maxCount,
                                    value.popularity[entry.personId] ?? 0)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("stats.actor.\(entry.personId)")
                        }
                    }
                    .transaction { $0.animation = nil }

                    if !rest.isEmpty {
                        DisclosureGroup("Mehr anzeigen (\(rest.count))", isExpanded: $isExpanded) {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 8)],
                                      alignment: .leading, spacing: 8) {
                                ForEach(displayedRest) { entry in
                                    Button { onSelect(entry) } label: {
                                        HStack(spacing: 6) {
                                            Text(entry.name).font(.caption)
                                            Text("\(entry.count)")
                                                .font(.caption2)
                                                .foregroundStyle(theme.metadata)
                                                .monospacedDigit()
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 7)
                                        .background(theme.palette?.inset ?? Color(.tertiarySystemBackground))
                                        .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityIdentifier("stats.actor.\(entry.personId)")
                                }
                            }
                            .transaction { $0.animation = nil }
                            .padding(.top, 6)
                            if rest.count > restLimit {
                                Button { showAll.toggle() } label: {
                                    HStack(spacing: 6) {
                                        Text(showAll ? "Weniger anzeigen" : "Noch mehr anzeigen")
                                            .font(.footnote.weight(.semibold))
                                        Image(systemName: showAll ? "chevron.up" : "chevron.down")
                                            .font(.caption)
                                            .foregroundStyle(theme.metadata)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .padding(.vertical, 6)
                                }
                                .buttonStyle(.plain)
                                .padding(.top, 2)
                            }
                        }
                        .font(.caption)
                        .foregroundStyle(theme.metadata)
                        .padding(.top, 2)
                    }
                    Text("Tippe einen Darsteller, um Details & passende Filme zu sehen.")
                        .font(.caption)
                        .foregroundStyle(theme.metadata)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stats.actors.card")
        .onScrollVisibilityChange(threshold: 0.01) { model.setVisibility($0, for: inputs) }
        .onChange(of: inputs, initial: true) { _, _ in updateInteraction() }
        .onChange(of: isExpanded) { _, _ in updateInteraction() }
        .onChange(of: isShowingDetails) { _, _ in updateInteraction() }
        .onDisappear { model.setVisibility(false, for: inputs) }
    }

    private func updateInteraction() {
        model.setInteraction(expanded: isExpanded, showingDetails: isShowingDetails, for: inputs)
    }
}

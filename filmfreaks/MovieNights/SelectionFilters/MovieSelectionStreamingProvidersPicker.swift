import Foundation
internal import SwiftUI

struct MovieSelectionStreamingProvidersPicker: View {
    @MovieNightTheme private var theme
    @ObservedObject var session: MovieSelectionFilterSession
    @ObservedObject var catalog: MovieSelectionCatalogModel
    @Environment(\.movieSelectionMetadata) private var metadata
    @State private var query = ""

    private var region: String { session.state.streaming.normalizedRegionCode ?? "" }
    private var providers: [TMDbWatchProvider] {
        WatchProviderPreferencesPresentation.filteredCatalog(catalog.providers, query: query)
    }
    private var absentSelection: [Int] {
        session.state.streaming.providerIDs.subtracting(Set(catalog.providers.map(\.provider_id))).sorted()
    }

    var body: some View {
        let displayedRegion = region
        let activation = session.activationRevision
        return List {
            Section {
                Text("\(WatchProvidersRegionSettings.germanDisplayName(for: region)) (\(region))")
                Text("Der Katalog enthält Anbieter, keine bestätigten Angebote für einen Film.")
                    .font(.footnote).foregroundStyle(theme.metadata)
                if catalog.isLoading { ProgressView("Anbieterkatalog wird geladen") }
                if let failure = catalog.failure {
                    Label(failure.message, systemImage: "exclamationmark.triangle")
                        .font(.footnote)
                }
                Button(catalog.didLoad ? "Katalog erneut laden" : "Katalog laden") {
                    Task { await loadCatalog() }
                }
                .disabled(catalog.isLoading || !session.isCurrentMetadataScope())
                if catalog.didLoad && catalog.providers.isEmpty {
                    Text("Der Katalog enthält für dieses Land keine Anbieter.")
                }
            }
            .movieNightRow()
            Section("Anbieter") {
                ForEach(providers) { provider in
                    let isSelected = session.state.streaming.providerIDs.contains(provider.provider_id)
                    Button {
                        guard session.canUseSelection(activation: activation),
                              session.state.streaming.normalizedRegionCode == displayedRegion else { return }
                        if session.state.streaming.providerIDs.contains(provider.provider_id) {
                            session.state.streaming.providerIDs.remove(provider.provider_id)
                        } else { session.state.streaming.providerIDs.insert(provider.provider_id) }
                    } label: {
                        WatchProviderPreferenceRowView(provider: provider, isSelected: isSelected, palette: theme.palette)
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
                if catalog.didLoad && !catalog.providers.isEmpty && providers.isEmpty {
                    Text("Keine Anbieter für diese Suche.")
                }
            }
            .movieNightRow()
            if !absentSelection.isEmpty {
                Section {
                    ForEach(absentSelection, id: \.self) { id in
                        Button("Anbieter \(id) abwählen") {
                            guard session.canUseSelection(activation: activation),
                                  session.state.streaming.normalizedRegionCode == displayedRegion else { return }
                            session.state.streaming.providerIDs.remove(id)
                        }
                            .frame(minHeight: 44, alignment: .leading)
                    }
                } header: {
                    Text("Weitere ausgewählte Anbieter")
                } footer: {
                    Text("Diese IDs sind im aktuell geladenen Katalog nicht enthalten. Ihre Auswahl bleibt erhalten.")
                        .foregroundStyle(theme.metadata)
                }
                .movieNightRow()
            }
        }
        .movieNightList()
        .navigationTitle("Streaminganbieter")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, prompt: "Anbieter suchen")
        .task(id: region) { await loadCatalog() }
        .onChange(of: session.revision) { _, _ in catalog.cancel() }
        .onChange(of: session.activationRevision) { _, _ in catalog.cancel() }
        .onChange(of: metadata?.groups?.discoveryTicket) { _, _ in catalog.cancel() }
        .onDisappear { catalog.cancel() }
    }

    private func loadCatalog() async {
        session.refreshDecision()
        let originalRegion = region
        let revision = session.revision
        let activation = session.activationRevision
        let ticket = metadata?.groups?.discoveryTicket
        await catalog.load(regionCode: originalRegion, service: metadata?.service) {
            session.isCurrentMetadataScope() && session.state.streaming.normalizedRegionCode == originalRegion
                && session.revision == revision && session.activationRevision == activation
                && metadata?.groups?.discoveryTicket == ticket
        }
    }
}

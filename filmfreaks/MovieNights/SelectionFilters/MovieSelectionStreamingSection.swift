import Foundation
internal import SwiftUI

struct MovieSelectionStreamingSection: View {
    @MovieNightTheme private var theme
    @ObservedObject var session: MovieSelectionFilterSession
    @StateObject private var catalog = MovieSelectionCatalogModel()

    var body: some View {
        Section {
            Toggle("Streamingfilter verwenden", isOn: $session.state.streaming.enabled)
            if session.state.streaming.enabled {
                NavigationLink {
                    MovieSelectionStreamingRegionPicker(regionCode: $session.state.streaming.regionCode)
                } label: {
                    LabeledContent("Land / Region", value: regionTitle)
                }
                Button("Persönliche Anbieter übernehmen") {
                    session.state.streaming = MovieSelectionPersonalProviderImport.selection(current: session.state.streaming)
                }.frame(minHeight: 44, alignment: .leading)
                NavigationLink {
                    MovieSelectionStreamingProvidersPicker(session: session, catalog: catalog)
                } label: {
                    LabeledContent("Streaminganbieter", value: "\(session.state.streaming.providerIDs.count) ausgewählt")
                }
                .disabled(session.state.streaming.normalizedRegionCode == nil)
                ForEach(MovieSelectionOfferType.allCases) { offer in
                    Toggle(offer.title, isOn: Binding(get: {
                        session.state.streaming.offerTypes.contains(offer)
                    }, set: { selected in
                        if selected { session.state.streaming.offerTypes.insert(offer) }
                        else { session.state.streaming.offerTypes.remove(offer) }
                    }))
                }
                if let message = session.state.streaming.validationMessage {
                    Label(message, systemImage: "exclamationmark.triangle")
                        .font(.callout).fixedSize(horizontal: false, vertical: true)
                }
            }
        } header: {
            Text("Streaming")
        } footer: {
            Text("Anbieter und Angebotsarten gelten jeweils als Oder. Genre, Laufzeit und Streaming müssen zusammen passen. Persönliche Anbieter sind nur eine lokale Vorauswahl für dieses Gerät, keine Abos der Gruppe. Diese Filterwahl ändert keine Einstellungen. Verfügbarkeitsdaten: TMDb / JustWatch.")
                .foregroundStyle(theme.metadata)
        }
        .movieNightRow()
        .onChange(of: session.revision) { _, _ in catalog.cancel() }
        .onChange(of: session.activationRevision) { _, _ in catalog.cancel() }
    }

    private var regionTitle: String {
        guard let region = session.state.streaming.normalizedRegionCode else { return "Bitte wählen" }
        return "\(WatchProvidersRegionSettings.germanDisplayName(for: region)) (\(region))"
    }
}

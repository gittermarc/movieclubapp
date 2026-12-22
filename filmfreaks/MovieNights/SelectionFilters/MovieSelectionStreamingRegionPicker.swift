import Foundation
internal import SwiftUI

/// A local planning choice, deliberately independent of the settings writer.
struct MovieSelectionStreamingRegionPicker: View {
    @MovieNightTheme private var theme
    @Binding var regionCode: String
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    private let regions = WatchProvidersRegionSettings.allRegions()

    private var filteredRegions: [WatchProvidersRegionSettings.RegionItem] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return regions.filter { term.isEmpty || $0.name.localizedCaseInsensitiveContains(term)
            || $0.code.localizedCaseInsensitiveContains(term) }
    }

    var body: some View {
        List(filteredRegions) { item in
            Button {
                regionCode = item.code
                dismiss()
            } label: {
                HStack(alignment: .firstTextBaseline) {
                    Text("\(item.flag) \(item.name) (\(item.code))").foregroundStyle(theme.text)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 8)
                    if item.code == regionCode {
                        Image(systemName: "checkmark").accessibilityHidden(true)
                    }
                }.frame(minHeight: 44)
            }
            .accessibilityValue(item.code == regionCode ? "Ausgewählt" : "Nicht ausgewählt")
            .accessibilityAddTraits(item.code == regionCode ? .isSelected : [])
            .movieNightRow()
        }
        .movieNightList()
        .navigationTitle("Streaming-Land")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, prompt: "Land oder Code suchen")
    }
}

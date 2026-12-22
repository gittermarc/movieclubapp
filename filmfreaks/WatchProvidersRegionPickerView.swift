//
//  WatchProvidersRegionPickerView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 16.01.26.
//

internal import SwiftUI

struct WatchProvidersRegionPickerView: View {
    @MovieDetailTheme private var theme

    @Environment(\.dismiss) private var dismiss

    @AppStorage(WatchProvidersRegionSettings.storageKey, store: DataSafetyRuntime.defaults)
    private var storedRegionCode: String = WatchProvidersRegionSettings.deviceRegionCode()

    @State private var searchText: String = ""

    private var deviceCode: String { WatchProvidersRegionSettings.deviceRegionCode() }

    private var isAutomatic: Bool {
        storedRegionCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var selectedCode: String {
        if let effective = WatchProvidersRegionSettings.effectiveRegionCode(from: storedRegionCode) {
            return effective
        }
        return deviceCode
    }

    private var regions: [WatchProvidersRegionSettings.RegionItem] {
        let all = WatchProvidersRegionSettings.allRegions()
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return all }

        return all.filter { item in
            item.name.localizedCaseInsensitiveContains(q)
            || item.code.localizedCaseInsensitiveContains(q)
        }
    }

    var body: some View {
        List {
            Section {
                Button {
                    storedRegionCode = "" // leer == automatisch
                    dismiss()
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Automatisch")
                            Text("Gerät: \(WatchProvidersRegionSettings.flagEmoji(for: deviceCode)) \(WatchProvidersRegionSettings.germanDisplayName(for: deviceCode)) (\(deviceCode))")
                                .font(.caption)
                                .foregroundStyle(theme.metadata)
                        }

                        Spacer()

                        if isAutomatic {
                            Image(systemName: "checkmark")
                                .foregroundStyle(.tint)
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(theme.text)
                .accessibilityAddTraits(isAutomatic ? .isSelected : [])
                .accessibilityIdentifier("providers.region.automatic")
            } header: {
                Text("Empfohlen").foregroundStyle(theme.metadata)
            } footer: {
                Text("Wenn du ein Land auswählst, zeigt die App die Streaming-Verfügbarkeit für dieses Land – unabhängig von deiner Gerätesprache.")
                    .foregroundStyle(theme.metadata)
            }
            .settingsRow()

            Section {
                let available = regions
                if available.isEmpty {
                    Text("Kein Land gefunden.").foregroundStyle(theme.metadata)
                }
                ForEach(available) { item in
                    Button {
                        storedRegionCode = item.code
                        dismiss()
                    } label: {
                        HStack {
                            Text("\(item.flag) \(item.name)")
                            Spacer()
                            Text(item.code)
                                .font(.caption.monospaced())
                                .foregroundStyle(theme.metadata)

                            if selectedCode == item.code && !isAutomatic {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.tint)
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(theme.text)
                    .accessibilityAddTraits(selectedCode == item.code && !isAutomatic ? .isSelected : [])
                }
            } header: {
                Text("Alle Länder").foregroundStyle(theme.metadata)
            }
            .settingsRow()
        }
        .settingsSurface()
        .navigationTitle("Streaming-Land")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Land oder Code suchen")
    }
}

#Preview {
    NavigationStack {
        WatchProvidersRegionPickerView()
    }
}

//
//  SearchResultPersonDetailSheet.swift
//  filmfreaks
//
//  Created by Marc Fechner on 17.01.26.
//

internal import SwiftUI

struct SRSelectedPerson: Identifiable {
    let id: Int
    let name: String
    let subtitle: String?
}

/// Personensheet im Stil der MovieDetailView/StatsView.
struct SRTMDbPersonDetailSheet: View {
    let personId: Int
    let fallbackName: String
    let roleOrCharacter: String?

    @Environment(\.dismiss) private var dismiss

    @State private var isLoading: Bool = false
    @State private var errorText: String? = nil
    @State private var details: TMDbPersonDetails? = nil
    @State private var isBioExpanded: Bool = false

    #if DEBUG && targetEnvironment(simulator)
    @Environment(\.personSheetTestClient) private var testClient
    #endif

    var body: some View {
        NavigationStack {
            PersonDetailScroll {
                PersonDetailContent(
                    isLoading: isLoading, error: errorText, details: details,
                    fallbackName: fallbackName, role: roleOrCharacter, expansion: $isBioExpanded
                )
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fertig") { dismiss() }
                        .accessibilityIdentifier("detail.person.done")
                }
            }
            .task {
                await load()
            }
        }
    }

    private func fetch() async throws -> TMDbPersonDetails {
        #if DEBUG && targetEnvironment(simulator)
        if let testClient, DataSafetyRuntime.currentSnapshot.requiresIsolation {
            return try await testClient.load(personId)
        }
        #endif
        return try await TMDbAPI.shared.fetchPersonDetails(id: personId)
    }

    private func load() async {
        await MainActor.run {
            isLoading = true
            errorText = nil
            details = nil
        }

        do {
            let fetched = try await fetch()
            await MainActor.run {
                details = fetched
                isLoading = false
            }
        } catch TMDbError.missingAPIKey {
            await MainActor.run {
                errorText = "TMDb API-Key fehlt."
                isLoading = false
            }
        } catch {
            await MainActor.run {
                errorText = "Fehler beim Laden der Personendaten."
                isLoading = false
            }
        }
    }
}

#if DEBUG
internal import SwiftUI

/// Records the actual selected person/trailer route without contacting an
/// external service. Content screens and their selection controls remain real.
@MainActor
struct MovieDetailUITestExternalDestination: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    let detail: String
    let identifier: String

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(title).font(.title2).fixedSize(horizontal: false, vertical: true)
                    Text(detail).textSelection(.enabled)
                }
                .padding()
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier(identifier)
            }
            .navigationTitle("Offline-Ziel")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                        .accessibilityIdentifier("movie.detail.fixture.destination.close")
                }
            }
        }
    }
}
#endif

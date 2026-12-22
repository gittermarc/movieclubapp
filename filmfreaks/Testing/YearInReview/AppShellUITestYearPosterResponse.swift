#if DEBUG && targetEnvironment(simulator)
import Combine
internal import SwiftUI

/// Deliberately return an already drawn image after the original story
/// was invalidated. Only the isolated test strip releases the callback.
@MainActor
final class AppShellUITestYearPosterResponse: ObservableObject {
    @Published private(set) var stage = "ready"
    private var held: CheckedContinuation<Void, Never>?

    func holdFirst() async {
        guard stage == "ready" else { return }
        await withCheckedContinuation { continuation in
            held = continuation
            stage = "held"
        }
        stage = "returned"
    }

    func release() {
        let pending = held
        held = nil
        pending?.resume()
    }
}

struct AppShellUITestYearPosterRelease: View {
    @ObservedObject var response: AppShellUITestYearPosterResponse
    var portrait = false

    var body: some View {
        Button(portrait ? "Person freigeben" : "Poster freigeben") { response.release() }
            .buttonStyle(.bordered)
            .frame(minHeight: 44)
            .disabled(response.stage != "held")
            .accessibilityIdentifier(portrait ? "shell.fixture.year.releasePerson" : "shell.fixture.year.releasePoster")
            .accessibilityValue(Text(verbatim: response.stage))
    }
}
#endif

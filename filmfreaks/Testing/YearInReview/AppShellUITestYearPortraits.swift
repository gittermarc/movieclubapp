#if DEBUG && targetEnvironment(simulator)
import Combine
import Foundation
internal import SwiftUI

/// All three routes terminate here. Only the explicit path receives a public
/// person number or a synthetic URL. Neither route touches a cache or transport.
@MainActor
final class AppShellUITestYearPortraits: ObservableObject {
    let response: AppShellUITestYearPosterResponse?
    private let local: Bool
    @Published private var lookups: [Int] = []
    @Published private var downloads: [Int] = []
    @Published private var cancelled = false

    init?(local: Bool) {
        guard AppShellUITestYearClubData.usesCredits else { return nil }
        let hold = AppShellUITestYearClubData.holdsPortrait
        response = hold ? AppShellUITestYearPosterResponse() : nil
        self.local = local && !hold
    }

    func read(_ evidence: YearInReviewImageEvidence, id: Int) -> ShellYearPortrait? {
        guard AppShellUITestYearClubData.usesCredits, local, evidence.includesPerson(id),
              let motif = ShellYearPortrait(rawValue: id), motif.belongs(to: evidence.filmID) else { return nil }
        return motif
    }

    var loader: YearInReviewImageClient.PersonLoad {
        { [weak self] id in
            try Task.checkCancellation()
            return await self?.details(id)
        }
    }

    private func details(_ id: Int) async -> YearInReviewPortraitSource? {
        guard AppShellUITestYearClubData.usesCredits else { return nil }
        lookups.append(id)
        guard !local, let motif = ShellYearPortrait(rawValue: id) else { return nil }
        // Deliberately return an otherwise valid path even after cancellation.
        // The real image session must reject the late result.
        if let response {
            await response.holdFirst()
            cancelled = Task.isCancelled
        }
        return YearInReviewPortraitSource(id: id, path: motif.path)
    }

    func request(_ url: URL) -> ShellYearPortrait? {
        guard AppShellUITestYearClubData.usesCredits,
              let motif = ShellYearPortrait.allCases.first(where: { $0.path == "/" + url.lastPathComponent })
        else { return nil }
        downloads.append(motif.rawValue)
        guard !local, lookups.contains(motif.rawValue),
              let parts = URLComponents(url: url, resolvingAgainstBaseURL: false),
              parts.scheme == "https", parts.host == "image.tmdb.org",
              parts.query == nil, parts.fragment == nil else { return nil }
        return motif
    }

    var status: String {
        guard AppShellUITestConfiguration.usesYearInReview else { return "inactive" }
        let people = lookups.sorted().map { String($0) }.joined(separator: ",")
        let photos = downloads.sorted().map { String($0) }.joined(separator: ",")
        return "ids[\(people)] photos[\(photos)] cancelled[\(cancelled)]"
    }
}

struct AppShellUITestYearPortraitProbe: View {
    @ObservedObject var source: AppShellUITestYearPortraits

    var body: some View {
        Text("P")
            .accessibilityValue(Text(verbatim: source.status))
            .accessibilityIdentifier("shell.fixture.year.portraits")
    }
}
#endif

#if DEBUG && targetEnvironment(simulator)
import Combine
import Foundation
internal import SwiftUI

/// One local permission for the wave poster drawn by ShellYearPosterCanvas.
/// A separate launch can withhold the image or delay the first delivery.
@MainActor
final class AppShellUITestYearCover: ObservableObject {
    let policy: YearInReviewCoverPolicy
    let response: AppShellUITestYearPosterResponse?
    private let grant: YearInReviewCoverGrant
    @Published private(set) var reads = 0
    @Published private(set) var revoked = false
    @Published private(set) var cancelled = false

    init?() {
        guard Self.enabled else { return nil }
        let poster = ShellYearPoster.tide
        let filmID = AppShellUITestYearInReview.id(poster.rawValue)
        let permission = YearInReviewCoverGrant(filmID: filmID, posterPath: poster.path)
        grant = permission
        policy = YearInReviewCoverPolicy { id in
            guard Self.enabled, id == filmID else { return nil }
            return permission
        }
        response = ProcessInfo.processInfo.arguments.contains("-shell-ui-year-ticket-hold")
            ? AppShellUITestYearPosterResponse() : nil
    }

    private static var enabled: Bool {
        let args = ProcessInfo.processInfo.arguments
        let allowed: Set<String> = ["-shell-ui-year-in-review", "-shell-ui-year-posters",
                                    "-shell-ui-year-missing", "-shell-ui-year-ticket", "-shell-ui-year-ticket-hold"]
        guard AppShellUITestConfiguration.usesYearInReview, args.contains("-shell-ui-year-ticket"),
              args.contains("-shell-ui-year-posters") != args.contains("-shell-ui-year-missing") else {
            return false
        }
        // The combined journey may reuse only the locally drawn Flut poster.
        // Hold, missing, profile and unrelated launch scenarios stay separate.
        if args.contains("-shell-ui-year-club-credits") {
            let journey: Set<String> = ["-shell-ui-year-in-review", "-shell-ui-year-posters",
                                        "-shell-ui-year-club-credits", "-shell-ui-year-ticket"]
            return AppShellUITestYearClubData.usesCredits
                && Set(args.filter { $0.hasPrefix("-shell-ui-") }) == journey
        }
        return args.allSatisfy { !$0.hasPrefix("-shell-ui-") || allowed.contains($0) }
    }

    /// The small montage at the statistics entry uses different pixel budgets.
    /// This probe never supplies a bitmap or answers a policy check itself.
    func record(_ evidence: YearInReviewImageEvidence, target: ImagePixelSize) {
        guard Self.enabled, target == ImagePixelSize(pixelsWide: 480, pixelsHigh: 720), evidence.tmdbID == nil,
              evidence.filmID == AppShellUITestYearInReview.id(ShellYearPoster.tide.rawValue),
              evidence.posterPath == ShellYearPoster.tide.path else { return }
        reads += 1
    }

    func holdIfRequested(_ poster: ShellYearPoster, target: ImagePixelSize) async {
        guard poster == .tide, target == ImagePixelSize(pixelsWide: 480, pixelsHigh: 720),
              let response, response.stage == "ready" else { return }
        await response.holdFirst()
        cancelled = Task.isCancelled
    }

    func revoke() {
        grant.revoke()
        revoked = true
    }
}

struct AppShellUITestYearCoverControls: View {
    @ObservedObject var source: AppShellUITestYearCover

    var body: some View {
        if let response = source.response {
            AppShellUITestYearPosterRelease(response: response)
        }
        Button("Cover sperren") { source.revoke() }
            .buttonStyle(.bordered)
            .frame(minHeight: 44)
            .disabled(source.revoked)
            .accessibilityIdentifier("shell.fixture.year.revokeCover")
            .accessibilityValue(Text(verbatim: String(source.reads) + (source.cancelled ? " cancelled" : "")))
    }
}
#endif

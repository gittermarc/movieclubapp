import Foundation

/// A future editor retains this whole value across double taps, IO retries and
/// explicit read-back checks. Identity and snapshot time are allocated once.
nonisolated struct MovieNightFilmPollCreationRequest: Equatable, Sendable {
    let command: MovieNightPollCommand

    init(event: MovieNightEvent, creatorID: UUID, title: String, note: String? = nil,
         options: [MovieNightPollFilmOption], source: MovieNightFilmPollSource? = nil,
         operationID: UUID = UUID(), now: Date = .now) throws {
        command = try MovieNightPollCommand.createFilmPoll(event: event, creatorID: creatorID,
            title: title, note: note, options: options, source: source, operationID: operationID, now: now)
    }
}

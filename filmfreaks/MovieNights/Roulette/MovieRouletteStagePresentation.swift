import Foundation

/// Reads an existing spin state. It never draws a winner or starts work.
struct MovieRouletteStagePresentation: Equatable {
    enum Phase: String { case empty, ready, drawing, winner }
    let phase: Phase
    let candidate: MovieRouletteCandidate?

    init(displayCandidates: [MovieRouletteCandidate], activeDisplayIndex: Int,
         isSpinning: Bool, winningCandidateId: UUID?) {
        if isSpinning {
            phase = .drawing
            candidate = nil
        } else if let winningCandidateId,
                  let winner = displayCandidates.first(where: { $0.id == winningCandidateId }) {
            phase = .winner
            candidate = winner
        } else if !displayCandidates.isEmpty {
            phase = .ready
            candidate = displayCandidates.indices.contains(activeDisplayIndex)
                ? displayCandidates[activeDisplayIndex] : displayCandidates.first
        } else {
            phase = .empty
            candidate = nil
        }
    }

    var title: String {
        switch phase {
        case .empty: return "Noch keine Filme im Topf"
        case .ready: return "Bereit zur Auslosung"
        case .drawing: return "Auslosung läuft"
        case .winner: return "Gewinnerfilm"
        }
    }
}

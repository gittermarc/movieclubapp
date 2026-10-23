internal import SwiftUI

extension AppShellView {
    func continuationAdmission(for request: MovieRatingFlowRequest) -> (@MainActor () -> Bool)? {
        guard request.continuationID != nil else { return nil }
        return { ratingContinuation.admits(request) }
    }

    var ratingContinuationAction: MovieRatingContinuationAction {
        MovieRatingContinuationAction(model: ratingContinuation, openNext: { runID in
            let handoffID = ratingContinuation.ownedHandoffID
            afterClosingSheet({
                guard let selection = ratingContinuation.run, selection.id == runID,
                      ratingContinuation.isCurrent(selection), handoffID != nil,
                      ratingHandoff.navigationRevision == handoffID,
                      navigation.context == selection.context.writeContext else { return }
                if let request = ratingContinuation.takeNextRequest(runID: runID) {
                    navigation.apply(.rating(request), context: request.writeContext)
                }
            }, onCancel: { ratingContinuation.cancel() })
        })
    }

    func startRatingContinuation(_ request: ClubHomeActionRequest) {
        guard request.context == clubHomeModel.contextProvider?(),
              case .navigate = resolveHomeAction(request),
              let runID = ratingContinuation.start(context: request.context) else {
            navigation.feedbackMessage = "Es sind gerade keine eindeutig fehlenden eigenen Bewertungen für diesen Durchlauf verfügbar."
            return
        }
        let handoffID = UUID()
        ratingContinuation.ownedHandoffID = handoffID
        ratingHandoff.request({ ratingContinuationAction.openNext(runID) },
            onCancel: { ratingContinuation.cancel() }, id: handoffID)
    }
}

//
//  MovieDetailView+Ratings.swift
//  filmfreaks
//
//  Created by Marc Fechner on 06.02.26.
//

internal import SwiftUI

extension MovieDetailView {

    // MARK: - Rating Helpers

    // Track user-originated writes at the binding boundary. Loading a stored rating
    // must not be mistaken for another user edit by an asynchronous onChange callback.
    var ratingScoresBinding: Binding<[RatingCriterion: Int]> {
        Binding(get: { localScores }, set: { newValue in
            guard newValue != localScores else { return }
            localScores = newValue
            ratingDraftDidChange()
        })
    }

    var ratingCommentBinding: Binding<String> {
        Binding(get: { localComment }, set: { newValue in
            guard newValue != localComment else { return }
            localComment = newValue
            ratingDraftDidChange()
        })
    }

    var ratingFazitBinding: Binding<Int?> {
        Binding(get: { localFazitScore }, set: { newValue in
            guard newValue != localFazitScore else { return }
            localFazitScore = newValue
            ratingDraftDidChange()
        })
    }

    private func ratingDraftDidChange() {
        ratingDraftRevision = UUID()
        hasPendingRatingChanges = true
    }

    var ratingEligibility: MovieRatingEligibility {
        MovieRatingEligibility(isBacklog: isBacklog)
    }

    func normalizedScoresFromLocal() -> [RatingCriterion: Int] {
        var scores: [RatingCriterion: Int] = [:]
        for criterion in RatingCriterion.allCases {
            scores[criterion] = localScores[criterion] ?? 0
        }
        return scores
    }

    func normalizedCommentFromLocal() -> String? {
        let trimmedComment = localComment.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmedComment.isEmpty ? nil : trimmedComment
    }

    func isAllDefault(scores: [RatingCriterion: Int], comment: String?, fazit: Int?) -> Bool {
        let allZero = RatingCriterion.allCases.allSatisfy { (scores[$0] ?? 0) == 0 }
        return allZero && comment == nil && fazit == nil
    }

    func saveRating() {
        let eligibility = movieStore.ratingEligibility(for: movie.id)
        guard eligibility.canSubmitRating else {
            hapticWarning()
            presentSaveToast(eligibility.feedbackText)
            return
        }

        guard let selectedUser = userStore.selectedUser else { return }

        let scores = normalizedScoresFromLocal()
        let finalComment = normalizedCommentFromLocal()
        let fazit = localFazitScore
        let name = selectedUser.name

        let existingIndex = movie.ratings.firstIndex(where: { r in
            if let rid = r.reviewerId { return rid == selectedUser.id }
            return r.reviewerName.trimmingCharacters(in: .whitespacesAndNewlines)
                .caseInsensitiveCompare(name.trimmingCharacters(in: .whitespacesAndNewlines)) == .orderedSame
        })
        let existingRating: Rating? = existingIndex.map { movie.ratings[$0] }

        if existingRating == nil, isAllDefault(scores: scores, comment: finalComment, fazit: fazit) {
            hasPendingRatingChanges = false
            hapticWarning()
            presentSaveToast("Keine Änderungen zum Speichern festgestellt")
            return
        }

        var newRating = Rating(
            reviewerId: selectedUser.id,
            reviewerName: name,
            scores: scores,
            comment: finalComment,
            fazitScore: fazit
        )

        if let index = existingIndex {
            let old = movie.ratings[index]
            newRating.id = old.id

            let oldComment = (old.comment ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let newComment = (newRating.comment ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

            let noScoreChanges = old.scores == newRating.scores
            let noCommentChanges = oldComment == newComment
            let noFazitChanges = old.fazitScore == newRating.fazitScore

            if noScoreChanges && noCommentChanges && noFazitChanges {
                hasPendingRatingChanges = false
                hapticWarning()
                presentSaveToast("Keine Änderungen zum Speichern festgestellt")
                return
            }
        }

        let submittedRating = newRating
        let token = MovieRatingEditorSaveToken(
            context: movieStore.ratingWriteContext,
            movieID: movie.id,
            reviewerID: selectedUser.id,
            draftRevision: ratingDraftRevision
        )

        Task {
            let result = await movieStore.upsertRating(
                for: token.movieID,
                rating: submittedRating,
                context: token.context
            )

            // A profile/group/movie switch or any later edit gives this completion
            // no authority over the current draft or its save feedback.
            guard token.matches(
                context: movieStore.ratingWriteContext,
                movieID: movie.id,
                reviewerID: userStore.selectedUser?.id,
                draftRevision: ratingDraftRevision
            ) else { return }

            if result.isLocallyAccepted {
                hasPendingRatingChanges = false
                hapticSuccess()
            } else {
                hasPendingRatingChanges = true
                hapticWarning()
            }
            presentSaveToast(result.feedbackText)
        }
    }

    func loadExistingRatingForSelectedUser() {
        ratingDraftRevision = UUID()
        toastDismissWorkItem?.cancel()
        showSaveToast = false
        guard let selectedUser = userStore.selectedUser else {
            localScores = [:]
            localComment = ""
            localFazitScore = nil
            hasPendingRatingChanges = false
            return
        }

        if let rating = movie.ratings.first(where: { r in
            if let rid = r.reviewerId { return rid == selectedUser.id }
            return r.reviewerName.trimmingCharacters(in: .whitespacesAndNewlines)
                .caseInsensitiveCompare(selectedUser.name.trimmingCharacters(in: .whitespacesAndNewlines)) == .orderedSame
        }) {
            var scores: [RatingCriterion: Int] = [:]
            for criterion in RatingCriterion.allCases {
                scores[criterion] = rating.scores[criterion] ?? 0
            }
            localScores = scores
            localComment = rating.comment ?? ""
            localFazitScore = rating.fazitScore
        } else {
            var scores: [RatingCriterion: Int] = [:]
            for criterion in RatingCriterion.allCases {
                scores[criterion] = 0
            }
            localScores = scores
            localComment = ""
            localFazitScore = nil
        }

        hasPendingRatingChanges = false
    }
}

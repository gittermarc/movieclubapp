//
//  StatsView+Calculations.swift
//  filmfreaks
//
//  Lightweight accessors for cached StatsViewModel snapshot.
//

import Foundation

extension StatsView {

    /// Rendering is gated synchronously, including before the next refresh task runs.
    var currentSnapshot: StatsSnapshot {
        viewModel.snapshot(for: statsRefreshInputs)
    }

    var currentLocationFilter: String? {
        selectionContext == movieStore.ratingWriteContext ? selectedLocationFilter : nil
    }

    // MARK: - Hero Copy

    var heroTitle: String {
        if let groupName = movieStore.currentGroupName {
            return "\(groupName) – Überblick"
        }
        return "Eure Filmgruppe – Überblick"
    }

    var heroSubtitle: String {
        let rangeText = selectedRange.rawValue
        let locText = currentLocationFilter ?? "Alle Orte"
        return "\(rangeText) • \(locText)"
    }

    // MARK: - Basis & Filter (cached)

    var moviesForCurrentTimeRange: [Movie] {
        currentSnapshot.moviesForCurrentTimeRange
    }

    var filteredMovies: [Movie] {
        currentSnapshot.filteredMovies
    }

    var availableLocations: [String] {
        currentSnapshot.availableLocations
    }

    func normalizedLocation(for movie: Movie) -> String {
        let trimmed = movie.watchedLocation?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? "Ohne Angabe" : trimmed
    }

    // MARK: - KPIs (cached)

    var totalRatingsCount: Int {
        currentSnapshot.totalRatingsCount
    }

    var numericRatingsCount: Int {
        currentSnapshot.numericRatingsCount
    }

    var activeReviewersCount: Int {
        currentSnapshot.activeReviewersCount
    }

    var ratedMoviesCount: Int {
        currentSnapshot.ratedMoviesCount
    }

    var ratingCoveragePercentText: String {
        currentSnapshot.ratingCoveragePercentText
    }

    // MARK: - Group Health (cached)

    var memberKeysSet: Set<String> {
        currentSnapshot.memberKeysSet
    }

    var activeReviewerKeysSet: Set<String> {
        currentSnapshot.activeReviewerKeysSet
    }

    var unratedMoviesCount: Int {
        currentSnapshot.unratedMoviesCount
    }

    var moviesRatedByAllActiveMembersCount: Int {
        currentSnapshot.moviesRatedByAllActiveMembersCount
    }

    var moviesRatedByAllMembersCount: Int {
        currentSnapshot.moviesRatedByAllMembersCount
    }

    // MARK: - Aggregationen (cached)

    var overallAverageRating: Double? {
        currentSnapshot.overallAverageRating
    }

    var mostRecentWatchedDate: Date? {
        currentSnapshot.mostRecentWatchedDate
    }

    var monthTrends: [StatsMonthTrend] {
        currentSnapshot.monthTrends
    }

    var moviesPerMonth: [(date: Date, count: Int)] {
        currentSnapshot.moviesPerMonth
    }

    var topRatedHighlights: [MovieHighlight] {
        currentSnapshot.topRatedHighlights
    }

    var controversialHighlights: [MovieHighlight] {
        currentSnapshot.controversialHighlights
    }

    // MARK: - Kritik vs TMDB (cached)

    var criticGapEntries: [CriticGapEntry] {
        currentSnapshot.criticGapEntries
    }

    var criticGapGroupHigher: [CriticGapEntry] {
        currentSnapshot.criticGapGroupHigher
    }

    var criticGapGroupLower: [CriticGapEntry] {
        currentSnapshot.criticGapGroupLower
    }

    // MARK: - Genres / Cast / Orte / Vorschläge (cached)

    var moviesByGenreRaw: [(genre: String, count: Int)] {
        currentSnapshot.moviesByGenreRaw
    }

    var genresDisplaySource: [(genre: String, count: Int)] {
        moviesByGenreRaw
    }

    var actorsByCountRaw: [ActorEntry] {
        viewModel.actorsModel.value(for: statsRefreshInputs).actors
    }

    var actorsDisplaySource: [ActorEntry] {
        actorsByCountRaw
    }

    var moviesByLocation: [(location: String, count: Int)] {
        currentSnapshot.moviesByLocation
    }

    var suggestionsByUser: [(name: String, count: Int)] {
        currentSnapshot.suggestionsByUser
    }

    var strongestCriterion: StatsCriterionAverageInsight? {
        currentSnapshot.strongestCriterion
    }

    var weakestCriterion: StatsCriterionAverageInsight? {
        currentSnapshot.weakestCriterion
    }

    var mostControversialCriterion: StatsCriterionControversyInsight? {
        currentSnapshot.mostControversialCriterion
    }

    var criterionReviewerHighlight: StatsCriterionReviewerHighlight? {
        currentSnapshot.criterionReviewerHighlight
    }

    var tasteTwins: StatsTastePairInsight? {
        currentSnapshot.tasteTwins
    }

    var frictionPair: StatsTastePairInsight? {
        currentSnapshot.frictionPair
    }

    var strictestReviewer: StatsReviewerBiasInsight? {
        currentSnapshot.strictestReviewer
    }

    var mostGenerousReviewer: StatsReviewerBiasInsight? {
        currentSnapshot.mostGenerousReviewer
    }

    var hotTakeReviewer: StatsHotTakeInsight? {
        currentSnapshot.hotTakeReviewer
    }

    var safePick: StatsPickInsight? {
        currentSnapshot.safePick
    }

    var daringPick: StatsPickInsight? {
        currentSnapshot.daringPick
    }

    var crowdPleaser: StatsPickInsight? {
        currentSnapshot.crowdPleaser
    }

    var bestAverageRatingSuggester: StatsSuggestionQualityInsight? {
        currentSnapshot.bestAverageRatingSuggester
    }

    var bestHitRateSuggester: StatsSuggestionQualityInsight? {
        currentSnapshot.bestHitRateSuggester
    }

    var mostControversialSuggester: StatsSuggestionQualityInsight? {
        currentSnapshot.mostControversialSuggester
    }

    var fastestToWatchSuggester: StatsSuggestionWatchTimingInsight? {
        currentSnapshot.fastestToWatchSuggester
    }

    func statsForUser(_ user: User) -> StatsUserStats {
        guard let s = currentSnapshot.userStatsByUserId[user.id] else {
            return StatsUserStats(movieCount: 0, ratingsCount: 0, averageRating: nil)
        }
        return s
    }
}

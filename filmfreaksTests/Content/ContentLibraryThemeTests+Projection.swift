import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

extension ContentLibraryThemeTests {
    @Test func spokenSourcesAreStableWithEveryBadgeAndRespectBothVisibilitySwitches() throws {
        let display = DisplaySettings.transient()
        var film = Movie(title: "Abend", year: "2025", tmdbRating: 6.8,
                         ratings: [Rating(reviewerName: "Marc", scores: [.music: 3])])
        film.watchedDate = Date(timeIntervalSince1970: 1_767_268_800)
        let date = try #require(film.watchedDateText)
        for preset in [DisplaySettings.AppearancePreset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            display.ratingDisplayMode = .fazitAverage
            for badge in RatingBadgeStyle.allCases {
                display.ratingBadgeStyle = badge
                for view in MovieViewStyle.allCases {
                    let caption = ContentMovieMetadata.linkLabel(movie: film, status: .missing,
                        display: display, style: view)
                    #expect(caption.contains(date))
                    #expect(caption.contains("da kein Fazit vergeben ist"))
                    #expect(caption.contains("Meine Bewertung fehlt"))
                    #expect(!caption.contains("TMDb"))
                }
            }
            display.showWatchedDate = false
            display.showRatings = false
            let hidden = ContentMovieMetadata.linkLabel(movie: film, status: .missing, display: display, style: .cards)
            #expect(hidden == "Abend, 2025, Meine Bewertung fehlt")
            let fallback = Movie(title: "Im Park", year: "", tmdbRating: 6.8)
            display.showRatings = true
            let value = try #require(ContentRatingValuePresentation.forLibrary(fallback, display: display))
            #expect(value.source == .tmdb)
            display.showTMDbRatingsInLists = false
            #expect(ContentRatingValuePresentation.forLibrary(fallback, display: display) == nil)
        }
    }

    @Test func visualChangesReuseTheFilteredClubProjectionAndDataChangesRebuildIt() async throws {
        typealias Sample = ContentBacklogClubExample
        typealias Club = MovieTasteClubFixture
        let display = DisplaySettings.transient()
        display.applyPreset(.redCarpet)
        let model = ContentMovieItemsModel()
        let member = ContentPersonalRatingContext(groupId: Club.group, userGroupId: Club.group,
            selectedUser: Club.strict, members: Club.members, writeContext: Sample.context)
        let taste = ContentBacklogTaste(scope: Sample.scope, memberGroupID: Club.group, members: Club.members)
        let history = Sample.history
        let film = Sample.film(76, "Kino am See", genre: 18)
        let other = Sample.film(77, "Im Park")
        func inputs(_ candidate: Movie) -> ContentMovieItemsModel.Inputs {
            ContentMovieItemsModel.Inputs(watchedMovies: history, backlogMovies: [candidate, other],
                watchedSearchText: "", backlogSearchText: "Kino", filterByUser: Club.quiet, sort: .ratingHigh,
                ratingDisplayMode: display.ratingDisplayMode, showTMDbRatingsInLists: display.showTMDbRatingsInLists,
                personalContext: member, backlogSort: .titleAZ, backlogTaste: taste)
        }
        let initial = inputs(film)
        let started = model.update(initial)
        #expect(started)
        try await dataSafetyEventually("Die gefilterte Club-Projektion muss vorliegen.") { !model.isBuilding }
        #expect(model.backlogItems(for: initial).map(\.movieId) == [film.id])
        let first = model.backlogItems.first?.clubMatch?.reason
        for preset in [DisplaySettings.AppearancePreset.driveIn, .redCarpet] {
            display.applyPreset(preset)
            display.showRatings = false
            display.posterGridDensity = .small
            display.cardStyle = .plain
            display.showWatchedLocation = true
            let same = inputs(film)
            #expect(initial.querySignature == same.querySignature)
            let rebuilt = model.update(same)
            #expect(!rebuilt && !model.isBuilding)
            #expect(model.backlogItems(for: same).first?.clubMatch?.reason == first)
        }
        display.ratingDisplayMode = display.ratingDisplayMode == .ratingAverage ? .fazitAverage : .ratingAverage
        let changedMode = model.update(inputs(film))
        #expect(changedMode)
        display.showTMDbRatingsInLists = false
        let changedSource = model.update(inputs(film))
        #expect(changedSource)
        var renamed = film
        renamed.title = "Am See"
        let changedFilm = model.update(inputs(renamed))
        #expect(changedFilm)
        try await dataSafetyEventually("Nach dem Titelwechsel darf kein alter Treffer bleiben.") { !model.isBuilding }
        #expect(model.backlogItems.isEmpty)
    }

    @Test func gridMinimumFollowsDensityAndLargerTextIndependentlyOfCardChoice() {
        let display = DisplaySettings.transient()
        for density in DisplaySettings.PosterGridDensity.allCases {
            display.posterGridDensity = density
            let grid = display.posterGridMetrics
            let minimum = ContentLibraryStyle.gridMinimum(grid, size: .large)
            #expect(minimum == grid.minColumnWidth)
            display.cardStyle = .plain
            #expect(ContentLibraryStyle.gridMinimum(display.posterGridMetrics, size: .large) == minimum)
            #expect(ContentLibraryStyle.gridMinimum(grid, size: .accessibility3) >= 200)
        }
    }
}

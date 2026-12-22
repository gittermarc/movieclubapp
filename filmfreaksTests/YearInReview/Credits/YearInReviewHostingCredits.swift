#if DEBUG && targetEnvironment(simulator)
internal import CoreGraphics
import Foundation
import Testing
@testable import filmfreaks

@MainActor
extension YearInReviewHostingStory {
    func checkCreditLayouts() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.prepareCredits()
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        let first = try await model.beginCredits()
        try #require(first.reel.credits?.person.name == "Liv Berg")
        try #require(first.reel.films.count == 3 && first.reel.credits?.roles.count == 2)
        try await checkScene(first, model: model, probe: .available)
        model.sendStory(.selectCreditPerson(66_002, token: first.reel.token), token: first.token)
        let next = try #require(model.storyPage)
        try #require(next.reel.credits?.person.name == "Jonas Bell")
        try await checkScene(next, model: model, probe: .loading)
        model.sendStory(.selectCreditRole(.directors, token: next.reel.token), token: next.token)
        let director = try #require(model.storyPage)
        try #require(director.reel.credits?.person.name == "Ada Winter")
        try #require(director.reel.credits?.people.count == 1 && director.reel.films.count == 2)
        try await checkScene(director, model: model, probe: .failed)
        setup.prepareCredits(YearInReviewModelSetup.longCreditYear())
        _ = try await model.finishedSnapshot()
        _ = try await model.beginCredits()
        for index in 0..<3 {
            let current = try #require(model.storyPage)
            let credits = try #require(current.reel.credits)
            try #require(credits.total == 4 && credits.people.count == 3 && credits.roles == [.cast])
            try #require(credits.pages == 3 && credits.page == index)
            try #require(credits.films.count == (index == 2 ? 1 : 3))
            try await checkScene(current, model: model, probe: index == 0 ? .available : nil)
            if index < 2 {
                model.sendStory(.selectCreditPage(index + 1, token: current.reel.token), token: current.token)
            }
        }
    }
}

@MainActor
extension YearInReviewHostingFrames {
    func checkCreditRows(_ label: String, texts: [YearInReviewLayoutPart]) throws {
        let heading = try #require(latest[.storyScene(.credits)])
        var previous: CGRect?
        var count = 0
        for part in texts {
            guard case .creditFilm(let index) = part else { continue }
            let frame = try #require(latest[part])
            #expect(index == count && heading.maxY <= frame.minY + 1, "\(label) · Name vor Belegfilm")
            if let previous {
                #expect(previous.maxY <= frame.minY + 1 || previous.maxX <= frame.minX + 1,
                        "\(label) · Reihenfolge der Filme")
            }
            previous = frame
            count += 1
        }
        #expect(count > 0 && count <= 3, "\(label) · Filme pro Seite")
    }
}
#endif

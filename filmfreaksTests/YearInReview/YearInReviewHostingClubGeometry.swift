#if DEBUG && targetEnvironment(simulator)
internal import CoreGraphics
import Testing
@testable import filmfreaks

@MainActor
extension YearInReviewHostingFrames {
    /// Choices are peers. Neither answer position nor long labels can
    /// change a single poster's size or push its title beyond the reveal.
    func checkChoices(_ label: String) throws {
        let question = try #require(latest[.storyScene(.quiz)])
        let first = try #require(latest[.storyChoice(0)])
        let reveal = try #require(latest[.storyReveal])
        var prior: CGRect?
        for index in 0..<3 {
            let poster = try #require(latest[.storyChoice(index)])
            let title = try #require(latest[.storyChoiceTitle(index)])
            #expect(abs(poster.width - first.width) <= 1 && abs(poster.height - first.height) <= 1,
                    "\(label) · unterschiedliche Größe der Antwortmotive")
            #expect(question.maxY <= poster.minY + 1 && poster.maxY <= title.minY + 1,
                    "\(label) · Lesereihenfolge bei der Antwort \(index)")
            if let prior {
                #expect(prior.maxX <= poster.minX + 1 || prior.maxY <= poster.minY + 1,
                        "\(label) · Reihenfolge der Plakate bei \(index)")
            }
            prior = poster.union(title)
            #expect(title.maxY <= reveal.minY + 1, "\(label) · Auflösung vor dem Titel \(index)")
        }
    }

    func checkArticles(_ label: String, texts: [Part]) throws {
        var previous: CGRect?
        for part in texts {
            switch part {
            case .storyScene:
                let scene: CGRect = try #require(latest[part])
                previous = scene
            case .storyResult:
                let area = try #require(latest[part])
                let above = try #require(previous)
                #expect(above.maxY <= area.minY + 1, "\(label) · Lesereihenfolge bei \(part)")
                previous = area
            default: break
            }
        }
    }
}
#endif

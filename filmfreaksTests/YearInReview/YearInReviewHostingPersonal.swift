#if DEBUG && targetEnvironment(simulator)
internal import CoreGraphics
import Foundation
import Testing
@testable import filmfreaks

@MainActor
extension YearInReviewHostingFrames {
    func checkGrades(_ label: String) throws {
        let prompt = try #require(latest[.storyScene(.memory)])
        let reveal = try #require(latest[.storyReveal])
        let first = try #require(latest[.storyChoice(0)])
        var previous: CGRect?
        for position in 0..<3 {
            let frame = try #require(latest[.storyChoice(position)])
            #expect(prompt.maxY <= frame.minY + 1 && frame.maxY <= reveal.minY + 1, "\(label) · Antwort")
            #expect(abs(frame.width - first.width) <= 1 && abs(frame.height - first.height) <= 1,
                    "\(label) · gleichwertige Notentasten")
            if let previous {
                #expect(previous.maxY <= frame.minY + 1 || previous.maxX <= frame.minX + 1,
                        "\(label) · Reihenfolge")
            }
            previous = frame
        }
    }
}

@MainActor
extension YearInReviewHostingStory {
    private typealias Own = YearInReviewHistory

    func checkPersonalLayouts() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Own.a
        let date = Own.instant("2026-03-01T12:00:00Z")
        let title = "Die letzte Vorstellung vor dem nächsten Morgengrauen am Atlantik"
        let name = "Marianne von der östlichen Seite des langen Flusses"
        let peer = User(id: Own.b.id, name: name)
        setup.users.users = [Own.a, peer]
        let group = setup.movies.currentGroupId
        var rows: [Movie] = []
        for key in UInt8(0)..<3 {
            let score = key == 0 ? 10 : 9
            var film = Own.film(31 + key, key == 0 ? title : "Film \(key)", date, [
                Own.row(51 + key, Own.a, score), Own.row(61 + key, peer, 9)
            ])
            film.groupId = group
            rows.append(film)
        }
        setup.movies.movies = rows
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        _ = try await model.openPersonalYear()
        model.startStory(generation: model.generation)
        let opening = try #require(model.storyPage)
        model.sendStory(.jump(.memory), token: opening.token)
        let question = try #require(model.storyPage)
        try await checkScene(question, model: model, moment: .memory, probe: .available)
        model.sendStory(.answerMemory(10, token: question.reel.token), token: question.token)
        let answer = try #require(model.storyPage)
        try #require(answer.memory?.correct == true)
        try await checkScene(answer, model: model, moment: .gap(1, retry: true), probe: .failed)
        model.sendStory(.next, token: answer.token)
        let twin = try #require(model.storyPage)
        try #require(twin.personal?.twins.first?.name == name)
        try await checkScene(twin, model: model, moment: .twin(1))

        setup.movies.movies = [rows[0]]
        _ = try await model.finishedSnapshot()
        model.startStory(generation: model.generation)
        let single = try #require(model.storyPage)
        try #require(single.scenes == [.opening, .calendar, .personalAward, .finale])
        model.sendStory(.jump(.personalAward), token: single.token)
        let award = try #require(model.storyPage)
        try await checkScene(award, model: model, moment: .personalAward(1))
        try await checkPersonalTies(setup, model: model, title: title, date: date)
    }

    private func checkPersonalTies(_ setup: YearInReviewModelSetup, model: YearInReviewModel,
                                   title: String, date: Date) async throws {
        let peers = [Own.b, Own.c, User(id: Own.id(4), name: "Gast"), User(id: Own.id(5), name: "Gast")]
        setup.users.users = [Own.a] + peers
        var films: [Movie] = []
        for key in UInt8(0)..<4 {
            var rows = [Own.row(61 + key, Own.a, nil, criteria: [.action: 2])]
            for (index, peer) in peers.enumerated() {
                rows.append(Own.row(70 + 4 * key + UInt8(index), peer, 7))
            }
            var film = Own.film(41 + key, title + " \(key)", date, rows)
            film.groupId = setup.movies.currentGroupId
            films.append(film)
        }
        setup.movies.movies = films
        _ = try await model.finishedSnapshot()
        model.startStory(generation: model.generation)
        let first = try #require(model.storyPage)
        model.sendStory(.jump(.memory), token: first.token)
        let direct = try #require(model.storyPage)
        try #require(direct.personal?.gaps.first?.source == .criteria)
        try await checkScene(direct, model: model, moment: .gap(4, retry: false))
        model.sendStory(.next, token: direct.token)
        let twins = try #require(model.storyPage)
        try await checkScene(twins, model: model, moment: .twin(4))
        model.sendStory(.next, token: twins.token)
        let award = try #require(model.storyPage)
        try await checkScene(award, model: model, moment: .personalAward(4))
    }
}
#endif

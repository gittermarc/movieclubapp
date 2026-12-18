#if DEBUG
import Foundation

/// Only raw local inputs. The real library computes the order and reasons.
@MainActor
enum AppShellUITestBacklogTaste {
    private static let director = CastMember(personId: 9909, name: "Mira Wolf")

    private static func key(_ group: String, _ number: UInt8) -> UUID {
        // launchRefresh("online") starts in the private discovery context.
        // Each seeded group must have distinct movie and rating identities.
        let area: UInt8
        switch group {
        case AppShellUITestGroupDiscoveryReader.ownedID: area = 0
        case AppShellUITestGroupDiscoveryReader.sharedID: area = 1
        case AppShellUITestFixture.groupA: area = 2
        case AppShellUITestFixture.groupB: area = 3
        default:
            return StableID.deterministicUUID(forName: "backlog-taste-\(number)", groupId: group)
        }
        return UUID(uuid: (9, 0, 0, 0, 0, 0, 0x40, 0, 0x80, 0, 0, 0, 0, 0, area, number))
    }

    static func watched(groupID: String) -> [Movie] {
        let members = AppShellUITestFixture.members
        return ["Nachtfahrt", "Unterwegs", "Zwischenzeit", "Wintertag"].enumerated().map { index, title in
            let positive = index < 2
            let day = AppShellUITestClubData.now.addingTimeInterval(-Double(index + 1) * 86_400)
            let ratings = members.enumerated().map { offset, member in
                Rating(id: key(groupID, UInt8(40 + 2 * index + offset)), reviewerId: member.id,
                       reviewerName: member.name, scores: [:], fazitScore: positive ? 9 : 2, updatedAt: day)
            }
            var movie = Movie(id: key(groupID, UInt8(index + 1)), title: title, year: "2020",
                              ratings: ratings, watchedDate: day, genreIds: [positive ? 28 : 18],
                              directors: positive ? [director] : nil)
            movie.groupId = groupID
            return movie
        }
    }

    static func backlog(groupID: String) -> [Movie] {
        let now = AppShellUITestClubData.now
        var first = Movie(id: key(groupID, 0x21), title: "Am Kanal", year: "2025",
                          genreIds: [18], addedAt: now.addingTimeInterval(-300))
        var second = Movie(id: key(groupID, 0x22), title: "Helle Nacht", year: "2024",
                           genreIds: [28], directors: [director], addedAt: now.addingTimeInterval(-600))
        first.groupId = groupID
        second.groupId = groupID
        return [first, second]
    }
}
#endif

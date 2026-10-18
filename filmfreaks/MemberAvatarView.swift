//
//  MemberAvatarView.swift
//  filmfreaks
//
//  Reusable image-or-initials avatar for a group member.
//

internal import SwiftUI

enum MemberAvatarInitials {
    static func text(for name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let words = trimmed.split(whereSeparator: { $0.isWhitespace })

        if words.count >= 2 {
            let first = words.first?.prefix(1) ?? "?"
            let last = words.last?.prefix(1) ?? "?"
            return String(first + last).uppercased()
        }

        guard trimmed.isEmpty == false else { return "?" }
        return String(trimmed.prefix(2)).uppercased()
    }
}

struct MemberAvatarView: View {

    let member: User?
    let fallbackName: String
    let groupId: String?
    let size: CGFloat
    let tintColor: Color
    let requestIdentity: String?

    @Environment(\.displayScale) private var displayScale
    @Environment(\.memberAvatarImageClient) private var client

    init(
        member: User?,
        fallbackName: String? = nil,
        groupId: String?,
        size: CGFloat,
        tintColor: Color = .accentColor,
        requestIdentity: String? = nil
    ) {
        self.member = member
        self.fallbackName = fallbackName ?? member?.name ?? ""
        self.groupId = groupId
        self.size = size
        self.tintColor = tintColor
        self.requestIdentity = requestIdentity
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(tintColor.opacity(0.14))

            CachedAsyncImage(url: avatarURL,
                targetPixelSize: ImagePixelSize(pointSize: CGSize(width: size, height: size), displayScale: displayScale),
                requestIdentity: requestIdentity) { phase in
                if case .success(let image) = phase {
                    image.resizable().scaledToFill()
                } else {
                    fallback
                }
            }
            .environment(\.cachedImageClient, client.images)
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(
            Circle()
                .stroke(Color.primary.opacity(0.08), lineWidth: 1)
        )
        .accessibilityLabel(accessibilityLabel)
    }

    private var avatarURL: URL? {
        guard let member else { return nil }
        return MemberAvatarImageRequest.url(fileURL: client.fileURL(member.id, groupId),
            groupId: groupId, memberId: member.id, version: member.avatarVersion)
    }

    @ViewBuilder
    private var fallback: some View {
        if fallbackName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            Image(systemName: "person.fill")
                .font(.system(size: max(10, size * 0.42)))
                .foregroundStyle(.secondary)
        } else {
            Text(MemberAvatarInitials.text(for: fallbackName))
                .font(.system(size: max(10, size * 0.34), weight: .bold, design: .rounded))
                .foregroundStyle(tintColor)
                .minimumScaleFactor(0.7)
        }
    }

    private var accessibilityLabel: String {
        let name = fallbackName.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "Mitglied" : name
    }
}

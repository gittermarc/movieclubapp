internal import SwiftUI

struct GroupSettingsSectionHeaderView: View {
    @MovieDetailTheme private var theme
    let title: String
    let subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.headline)
                .foregroundStyle(theme.text)
                .accessibilityAddTraits(.isHeader)

            if let subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(theme.metadata)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

struct GroupSettingsCardContainer<Content: View, BackgroundDecoration: View>: View {
    @MovieDetailTheme private var theme
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility
    let isHighlighted: Bool
    let content: Content
    let backgroundDecoration: BackgroundDecoration

    init(
        isHighlighted: Bool = false,
        @ViewBuilder backgroundDecoration: () -> BackgroundDecoration,
        @ViewBuilder content: () -> Content
    ) {
        self.isHighlighted = isHighlighted
        self.backgroundDecoration = backgroundDecoration()
        self.content = content()
    }

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(displaySettings.metrics.cardPadding + 4)
            .background {
                cardShape
                    .fill(GroupCardColors(theme: theme, highlighted: isHighlighted).surface)
                    .overlay {
                        if !accessibility.reduceTransparency && !accessibility.increasedContrast {
                            backgroundDecoration.clipShape(cardShape)
                        }
                    }
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)
            }
            .overlay {
                if theme.palette != nil && theme.plain && !isHighlighted && !accessibility.increasedContrast {
                    Rectangle().fill(borderColor).frame(height: 1)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                } else {
                    cardShape.strokeBorder(borderColor, lineWidth: accessibility.increasedContrast || isHighlighted ? 1.5 : 1)
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                }
            }
            .shadow(color: shadowColor, radius: isHighlighted ? 12 : 5, x: 0, y: isHighlighted ? 6 : 2)
    }

    private var cardShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius, style: .continuous)
    }

    private var borderColor: Color {
        if let outline = GroupCardColors(theme: theme, highlighted: isHighlighted).outline {
            return outline
        }
        if accessibility.increasedContrast {
            return MovieRatingCardStyle.border(tint: displaySettings.tintColor, accessibility: accessibility)
        }
        if isHighlighted {
            return displaySettings.tintColor.opacity(0.32)
        }
        return Color.primary.opacity(0.06)
    }

    private var shadowColor: Color {
        if theme.palette != nil { return .clear }
        if isHighlighted {
            return displaySettings.tintColor.opacity(0.10)
        }
        return Color.black.opacity(0.04)
    }
}

extension GroupSettingsCardContainer where BackgroundDecoration == EmptyView {
    init(isHighlighted: Bool = false, @ViewBuilder content: () -> Content) {
        self.init(isHighlighted: isHighlighted, backgroundDecoration: { EmptyView() }, content: content)
    }
}

struct GroupSettingsHeroCardView: View {
    @MovieDetailTheme private var theme
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility

    let currentGroupName: String
    let activeGroupBadgeText: String
    let detailText: String
    let summaryText: String
    let snapshot: GroupSettingsActiveCardSnapshot
    let canShareActiveGroup: Bool
    let canSwitchToLocalGroup: Bool
    let isPerformingGroupAction: Bool
    let onShareActiveGroup: () -> Void
    let onSwitchToLocalGroup: () -> Void

    var body: some View {
        GroupSettingsCardContainer(
            isHighlighted: true,
            backgroundDecoration: {
                GroupSettingsHeroCardBackdropView(snapshot: snapshot)
            }
        ) {
            VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing) {
                GroupSettingsCardHeader(name: currentGroupName, subtitle: nil,
                    detail: detailText, badge: activeGroupBadgeText)

                if let memberSummaryText = snapshot.memberSummaryText {
                    GroupSettingsMemberSummary(snapshot: snapshot, text: memberSummaryText)
                }

                if let recentActivityText = snapshot.recentActivityText {
                    GroupSettingsRecentActivity(text: recentActivityText)
                }

                Text(summaryText)
                    .font(.subheadline)
                    .foregroundStyle(accessibility.increasedContrast ? theme.text : theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("groups.active.summary")

                if canShareActiveGroup || canSwitchToLocalGroup {
                    MovieRatingAdaptiveGrid(minimumColumnWidth: 215) {
                        actionButtons
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var actionButtons: some View {
        if canShareActiveGroup {
            Button(action: onShareActiveGroup) {
                GroupSettingsActionLabel(title: "Gruppe teilen", systemImage: "person.2.badge.plus")
            }
            .appearancePrimaryAction(displaySettings)
            .disabled(isPerformingGroupAction)
            .accessibilityIdentifier("groups.active.share")
        }

        if canSwitchToLocalGroup {
            Button(action: onSwitchToLocalGroup) {
                GroupSettingsActionLabel(title: "Zu lokal wechseln", systemImage: "iphone")
            }
            .appearanceSecondaryAction(displaySettings)
            .disabled(isPerformingGroupAction)
            .accessibilityIdentifier("groups.active.local")
        }
    }
}

struct GroupSettingsHeroCardBackdropView: View {
    @MovieDetailTheme private var theme
    @EnvironmentObject private var displaySettings: DisplaySettings

    let snapshot: GroupSettingsActiveCardSnapshot

    var body: some View {
        let colors = GroupCardColors(theme: theme, highlighted: true)
        let accent = theme.palette?.accent ?? displaySettings.tintColor
        ZStack {
            LinearGradient(
                colors: [
                    accent.opacity(0.16),
                    accent.opacity(0.06),
                    Color.clear
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            HStack(spacing: 0) {
                Spacer(minLength: 0)

                ZStack(alignment: .trailing) {
                    if let backgroundPosterURL = snapshot.backgroundPosterURL {
                        posterBackdrop(url: backgroundPosterURL)
                    } else {
                        fallbackBackdrop
                    }
                }
                .frame(width: 132)
            }

            LinearGradient(
                colors: [
                    colors.surface,
                    colors.surface.opacity(0.92),
                    colors.surface.opacity(colors.trailingOpacity)
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
        }
        .compositingGroup()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func posterBackdrop(url: URL) -> some View {
        CachedAsyncImage(url: url) { phase in
            switch phase {
            case .success(let image):
                image
                    .resizable()
                    .scaledToFill()
            case .empty, .failure:
                fallbackBackdrop
            @unknown default:
                fallbackBackdrop
            }
        }
        .opacity(0.22)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .mask(
            LinearGradient(
                colors: [.clear, .black, .black],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
    }

    private var fallbackBackdrop: some View {
        Image(systemName: snapshot.backgroundSystemImage)
            .font(.system(size: 74, weight: .semibold))
            .foregroundStyle((theme.palette?.accent ?? displaySettings.tintColor).opacity(0.12))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
            .padding(.trailing, 14)
    }
}

struct GroupSettingsGroupCardView: View {
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var textSize
    let title: String
    let subtitle: String
    let detailText: String
    let badgeText: String
    let isActive: Bool
    let isPerformingGroupAction: Bool
    let primaryActionTitle: String
    let primaryActionSystemImage: String
    let onPrimaryAction: () -> Void
    let onShareAction: (() -> Void)?
    let destructiveActionTitle: String?
    let destructiveActionSystemImage: String?
    let onDestructiveAction: (() -> Void)?
    var areCloudActionsAvailable = true
    var accessibilityGroupID: String? = nil

    var body: some View {
        GroupSettingsCardContainer(isHighlighted: isActive) {
            VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing) {
                GroupSettingsCardHeader(name: title, subtitle: subtitle, detail: detailText,
                    badge: badgeText, groupID: accessibilityGroupID)

                GroupSettingsAdaptiveRow(minimumTextWidth: 175, textIndex: 0) {
                    primaryButton
                    if onShareAction != nil || onDestructiveAction != nil {
                        secondaryActions
                    }
                }
            }
        }
    }

    private var secondaryActions: some View {
        let spacing = displaySettings.metrics.cardInnerSpacing
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: spacing))
            : AnyLayout(HStackLayout(spacing: spacing))
        return layout {
            if let onShareAction {
                Button(action: onShareAction) {
                    secondaryLabel("Gruppe teilen", systemImage: "person.2.badge.plus")
                }
                .appearanceSecondaryAction(displaySettings)
                .disabled(isPerformingGroupAction || !areCloudActionsAvailable)
                .accessibilityLabel("Gruppe teilen")
                .accessibilityIdentifier(actionIdentifier("share"))
            }

            if let destructiveActionTitle,
               let destructiveActionSystemImage,
               let onDestructiveAction {
                Menu {
                    Button(role: .destructive, action: onDestructiveAction) {
                        Label(destructiveActionTitle, systemImage: destructiveActionSystemImage)
                    }
                } label: {
                    secondaryLabel("Weitere Optionen", systemImage: "ellipsis.circle")
                }
                .buttonStyle(.bordered)
                .disabled(isPerformingGroupAction || !areCloudActionsAvailable)
                .accessibilityLabel("Weitere Optionen")
                .accessibilityIdentifier(actionIdentifier("options"))
            }
        }
    }

    @ViewBuilder
    private func secondaryLabel(_ title: String, systemImage: String) -> some View {
        if textSize.isAccessibilitySize {
            GroupSettingsActionLabel(title: title, systemImage: systemImage)
        } else {
            Image(systemName: systemImage)
                .frame(minWidth: 44, minHeight: 44)
        }
    }

    @ViewBuilder
    private var primaryButton: some View {
        if isActive {
            Button(action: {}) {
                Text("Aktiv")
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .appearanceSecondaryAction(displaySettings)
            .disabled(true)
            .accessibilityIdentifier(actionIdentifier("switch"))
        } else {
            Button(action: onPrimaryAction) {
                GroupSettingsActionLabel(title: primaryActionTitle, systemImage: primaryActionSystemImage)
            }
            .appearancePrimaryAction(displaySettings)
            .disabled(isPerformingGroupAction || !areCloudActionsAvailable)
            .accessibilityIdentifier(actionIdentifier("switch"))
        }
    }

    private func actionIdentifier(_ action: String) -> String {
        accessibilityGroupID.map { "groups.discovery.\(action).\($0)" } ?? ""
    }
}

struct GroupSettingsCreateGroupCardView: View {
    @MovieDetailTheme private var theme
    @Binding var newCloudGroupName: String
    let isDisabled: Bool
    let onCreateGroup: () -> Void

    private var trimmedGroupName: String {
        newCloudGroupName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        GroupSettingsCardContainer {
            VStack(alignment: .leading, spacing: 14) {
                Text("Erstelle eine eigene Cloud-Gruppe, um Listen, Mitglieder und Aktivitäten mit anderen zu teilen.")
                    .font(.footnote)
                    .foregroundStyle(theme.metadata)

                GroupNameField(title: "Name der Gruppe", text: $newCloudGroupName)
                    .textInputAutocapitalization(.words)
                    .submitLabel(.done)
                    .onSubmit {
                        guard !trimmedGroupName.isEmpty, !isDisabled else { return }
                        onCreateGroup()
                    }

                Button(action: onCreateGroup) {
                    GroupSettingsActionLabel(title: "Neue Gruppe erstellen", systemImage: "plus.circle.fill")
                }
                .appearancePrimaryAction()
                .disabled(trimmedGroupName.isEmpty || isDisabled)
            }
        }
    }
}

struct GroupSettingsEmptyStateCardView: View {
    @MovieDetailTheme private var theme
    let message: String

    var body: some View {
        GroupSettingsCardContainer {
            VStack(alignment: .leading, spacing: 10) {
                Label("Noch keine Cloud-Gruppen", systemImage: "icloud.slash")
                    .font(.headline)
                    .foregroundStyle(theme.text)

                Text(message)
                    .font(.footnote)
                    .foregroundStyle(theme.metadata)
            }
        }
    }
}

private struct GroupSettingsActionLabel: View {
    let title: String
    let systemImage: String
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        HStack {
            if !textSize.isAccessibilitySize {
                Image(systemName: systemImage)
                    .accessibilityHidden(true)
            }
            Text(title)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityLabel(Text(title))
    }
}

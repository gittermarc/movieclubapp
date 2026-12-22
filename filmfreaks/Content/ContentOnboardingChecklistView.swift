//
//  ContentOnboardingChecklistView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 05.02.26.
//

internal import SwiftUI

/// Quick-Start / Setup-Checkliste, die neuen Gruppen den Einstieg erleichtert.
///
/// Ziel: UI aus der ContentView ziehen (UI-only).
struct ContentOnboardingChecklistView: View {

    @Binding var isExpanded: Bool

    let stepsCompletedCount: Int

    let isGroupStepComplete: Bool
    let isMembersStepComplete: Bool
    let isFirstMovieStepComplete: Bool
    let isFirstRatingStepComplete: Bool

    let hasAnyMoviesInCurrentGroup: Bool

    let onTapGroups: () -> Void
    let onTapMembers: () -> Void
    let onTapSearch: () -> Void
    @ClubHomeTheme private var colors
    @EnvironmentObject private var display: DisplaySettings

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(colors.access.reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.85)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "sparkles")
                        .foregroundStyle(.tint)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Quick Start")
                            .font(.subheadline.weight(.semibold))
                        Text("\(stepsCompletedCount) von 4 erledigt")
                            .font(.caption)
                            .foregroundStyle(colors.details)
                    }

                    Spacer()

                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(colors.details)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(isExpanded ? "Ausgeklappt" : "Eingeklappt")

            if isExpanded {
                VStack(alignment: .leading, spacing: 10) {
                    ContentOnboardingRow(
                        isDone: isGroupStepComplete,
                        title: "Gruppe einrichten",
                        subtitle: "Erstellen oder per iCloud-Einladung beitreten",
                        actionTitle: "Gruppen",
                        action: onTapGroups
                    )

                    ContentOnboardingRow(
                        isDone: isMembersStepComplete,
                        title: "Mitglieder hinzufügen",
                        subtitle: "Damit Bewertungen & Vorschläge Sinn ergeben",
                        actionTitle: "Mitglieder",
                        action: onTapMembers
                    )

                    ContentOnboardingRow(
                        isDone: isFirstMovieStepComplete,
                        title: "Ersten Film hinzufügen",
                        subtitle: "Suche bei TMDb und pack ihn in „Gesehen“ oder Backlog",
                        actionTitle: "Suche",
                        action: onTapSearch
                    )

                    ContentOnboardingRow(
                        isDone: isFirstRatingStepComplete,
                        title: "Erste Bewertung abgeben",
                        subtitle: hasAnyMoviesInCurrentGroup
                            ? "Tippe auf einen Film in der Liste und bewerte ihn"
                            : "Sobald ein Film drin ist, kannst du ihn bewerten",
                        actionTitle: nil,
                        action: nil
                    )
                }
                .padding(.top, 2)
            }
        }
        .foregroundStyle(colors.text)
        .padding(colors.palette == nil ? 12 : display.metrics.cardPadding + 6)
        .background {
            if colors.palette != nil {
                shape.fill(colors.surface(emphasized: false))
            } else if colors.access.reduceTransparency || colors.access.increasedContrast {
                shape.fill(colors.card)
            } else {
                shape.fill(.thinMaterial)
            }
        }
        .overlay {
            let fallback = colors.palette == nil ? Color.black.opacity(0.06) : Color.clear
            shape.strokeBorder(colors.edge(emphasized: false) ?? fallback,
                               lineWidth: colors.edgeWidth(emphasized: false))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .shadow(color: colors.palette == nil ? Color.black.opacity(0.06) : .clear, radius: 10, x: 0, y: 6)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: colors.palette == nil ? 16 : display.cardCornerRadius, style: .continuous)
    }
}

private struct ContentOnboardingRow: View {

    let isDone: Bool
    let title: String
    let subtitle: String
    let actionTitle: String?
    let action: (() -> Void)?
    @Environment(\.dynamicTypeSize) private var size
    @EnvironmentObject private var display: DisplaySettings
    @ClubHomeTheme private var colors

    private var layout: AnyLayout {
        if size.isAccessibilitySize {
            return AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
        }
        return AnyLayout(HStackLayout(alignment: .top, spacing: 12))
    }

    var body: some View {
        layout {
            Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                .font(.title3)
                .foregroundStyle(isDone ? Color.green : (colors.palette?.metadata ?? Color.secondary))
                .accessibilityLabel(isDone ? "Erledigt" : "Offen")
                .padding(.top, 1)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(colors.details)
            }
            .fixedSize(horizontal: false, vertical: true)

            if !size.isAccessibilitySize { Spacer(minLength: 0) }

            if let actionTitle, let action, !isDone {
                Button(action: action) {
                    Text(actionTitle)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .font(.caption.weight(.semibold))
                .appearanceSecondaryAction(display)
            }
        }
        .accessibilityElement(children: .contain)
    }
}

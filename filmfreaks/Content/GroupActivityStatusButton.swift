//
//  GroupActivityStatusButton.swift
//  filmfreaks
//
//  Created on 15.04.26.
//

internal import SwiftUI

struct GroupActivityStatusButton: View {

    let tintColor: Color
    let newEventsCount: Int
    var usesCompactLabel = false
    var surfacePalette: AppearancePalette? = nil
    let action: () -> Void

    private var fill: Color {
        guard let surfacePalette else {
            return hasNewEvents ? tintColor.opacity(0.12) : Color.primary.opacity(0.05)
        }
        return hasNewEvents ? surfacePalette.softAccent : surfacePalette.inset
    }

    private var border: Color {
        guard let surfacePalette else {
            return hasNewEvents ? tintColor.opacity(0.18) : Color.primary.opacity(0.08)
        }
        return surfacePalette.accessibility.increasedContrast ? surfacePalette.controlOutline : .clear
    }

    private var hasNewEvents: Bool {
        newEventsCount > 0
    }

    private var newEventsBadgeText: String {
        if newEventsCount > 9 {
            return "9+"
        }
        return String(newEventsCount)
    }

    var body: some View {
        Button(action: action) {
            Group {
                if usesCompactLabel {
                    compactContent
                } else {
                    ViewThatFits(in: .horizontal) {
                        fullContent
                        compactContent
                        iconOnlyContent
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(minWidth: 44, minHeight: 44)
            .background(
                Capsule(style: .continuous)
                    .fill(fill)
            )
            .overlay(
                Capsule(style: .continuous)
                    .stroke(border, lineWidth: 1)
            )
            .contentShape(Capsule(style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityHint("Öffnet die Gruppenaktivität")
    }

    private var fullContent: some View {
        HStack(spacing: 8) {
            statusIcon

            Text("Aktivität")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(surfacePalette.map { AnyShapeStyle($0.text) } ?? AnyShapeStyle(.primary))
                .lineLimit(1)

            if hasNewEvents {
                badgeText
            }
        }
        .fixedSize(horizontal: true, vertical: true)
    }

    private var compactContent: some View {
        HStack(spacing: 8) {
            statusIcon

            if hasNewEvents {
                badgeText
            }
        }
        .fixedSize(horizontal: true, vertical: true)
    }

    private var iconOnlyContent: some View {
        statusIcon
            .overlay(alignment: .topTrailing) {
                if hasNewEvents {
                    Circle()
                        .fill(tintColor)
                        .frame(width: 8, height: 8)
                        .offset(x: 3, y: -3)
                        .accessibilityHidden(true)
                }
            }
            .fixedSize(horizontal: true, vertical: true)
    }

    private var statusIcon: some View {
        Image(systemName: hasNewEvents ? "sparkles" : "clock.arrow.circlepath")
            .font(.caption.weight(.semibold))
            .foregroundStyle(hasNewEvents ? tintColor : (surfacePalette?.metadata ?? .secondary))
    }

    private var badgeText: some View {
        Text(newEventsBadgeText)
            .font(.caption2.weight(.bold))
            .monospacedDigit()
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(surfacePalette?.softAccent ?? tintColor.opacity(0.16))
            .foregroundStyle(tintColor)
            .clipShape(Capsule())
            .accessibilityLabel("\(newEventsCount) neue Aktivitäten")
    }

    private var accessibilityLabel: String {
        if hasNewEvents {
            return "Aktivität, \(newEventsCount) neue Einträge"
        }
        return "Aktivität"
    }
}

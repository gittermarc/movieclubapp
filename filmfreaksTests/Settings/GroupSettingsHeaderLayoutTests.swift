import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct GroupSettingsHeaderLayoutTests {
    @Test(arguments: [280.0, 320.0, 768.0, 1_024.0], [DynamicTypeSize.large, .accessibility5])
    func longNamesAndStatusKeepTheirNaturalHeight(width: Double, size: DynamicTypeSize) throws {
        let name = String(repeating: "Filmfreunde aus der ersten Reihe des alten Lichtspielhauses in Germering und Umgebung ", count: 6)
        let detail = String(repeating: "Die Verbindung wurde während der Prüfung der Freigabe unterbrochen. ", count: 4)
        // Even a wide header has to stack when the badge itself needs multiple lines.
        let status = String(repeating: "Zugriff auf die gespeicherte Gruppe noch nicht bestätigt. ", count: 7)
        let badge = try RatingQualityLayoutSupport.measure(GroupSettingsBadgeView(text: status), width: width, size: size)
        let badgeText = try RatingQualityLayoutSupport.measure(
            Text(status).font(.caption.weight(.semibold)).fixedSize(horizontal: false, vertical: true),
            width: width, size: size)
        #expect(badge.width <= width + 1 && badge.height >= badgeText.height - 1)
        for active in [true, false] {
            let header = GroupSettingsCardHeader(name: name, subtitle: active ? nil : "Geteilte Gruppe",
                detail: detail, badge: status)
            let brief = GroupSettingsCardHeader(name: "Club", subtitle: active ? nil : "Geteilte Gruppe",
                detail: detail, badge: status)
            let font: Font = active ? .title3.weight(.semibold) : .headline
            let reference = VStack(alignment: .leading, spacing: 0) {
                if active { Text("Aktive Gruppe").font(.headline) }
                Text(name).font(font)
                if !active { Text("Geteilte Gruppe").font(.subheadline.weight(.medium)) }
                Text(detail).font(.footnote)
            }
            .fixedSize(horizontal: false, vertical: true)
            let actual = try RatingQualityLayoutSupport.measure(header, width: width, size: size)
            let natural = try RatingQualityLayoutSupport.measure(reference, width: width, size: size)
            let baseline = try RatingQualityLayoutSupport.measure(brief, width: width, size: size)
            let fullName = try RatingQualityLayoutSupport.measure(
                Text(name).font(font).fixedSize(horizontal: false, vertical: true), width: width, size: size)
            let shortName = try RatingQualityLayoutSupport.measure(Text("Club").font(font), width: width, size: size)
            #expect(abs(actual.width - width) < 1)
            #expect(actual.height.isFinite && actual.height >= natural.height + badge.height - 1)
            #expect(actual.height - baseline.height >= fullName.height - shortName.height - 1)
        }
    }

    @Test func theBadgeMovesBelowShortTextWhenSpaceIsTightOrTypeIsAccessible() throws {
        let status = "Nicht verfügbar"
        let badge = GroupSettingsBadgeView(text: status)
        let regularBadge = try RatingQualityLayoutSupport.measure(badge, width: 280)
        let largeBadge = try RatingQualityLayoutSupport.measure(badge, width: 1_024, size: .accessibility5)
        for active in [true, false] {
            let header = GroupSettingsCardHeader(name: "Club", subtitle: active ? nil : "Cloud",
                detail: "Info", badge: status)
            let compact = try RatingQualityLayoutSupport.measure(header, width: 280)
            let wide = try RatingQualityLayoutSupport.measure(header, width: 1_024)
            #expect(compact.height >= wide.height + regularBadge.height - 1)

            let largest = try RatingQualityLayoutSupport.measure(header, width: 1_024, size: .accessibility5)
            let copy = VStack(spacing: 0) {
                if active { Text("Aktive Gruppe").font(.headline) }
                Text("Club").font(active ? .title3.weight(.semibold) : .headline)
                if !active { Text("Cloud").font(.subheadline.weight(.medium)) }
                Text("Info").font(.footnote)
            }
            let text = try RatingQualityLayoutSupport.measure(copy, width: 1_024, size: .accessibility5)
            #expect(largest.height >= text.height + largeBadge.height - 1)
        }
    }
}

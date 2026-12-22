internal import SwiftUI

/// Grid and agenda share the selected pair. A marker on a cobalt fill
/// needs the same white ink as the day number, never a second blue.
struct MovieNightCalendarDayColors {
    let fill: Color
    let text: Color
    let secondary: Color
    let marker: Color
    let border: Color
}

extension AppearancePalette {
    func calendarDayColors(selected: Bool, today: Bool) -> MovieNightCalendarDayColors {
        if selected {
            return MovieNightCalendarDayColors(
                fill: selection.fill, text: selection.foreground,
                secondary: selection.foreground, marker: selection.foreground,
                border: controlOutline
            )
        }
        return MovieNightCalendarDayColors(
            fill: today ? dateSurface : inset, text: text,
            secondary: metadata, marker: accent,
            border: today || accessibility.increasedContrast ? controlOutline : separator
        )
    }
}

internal import SwiftUI

struct ClubHomeNoMovieNightView: View {
    let isLoading: Bool
    let hasRefreshMessage: Bool
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing + 4) {
            Label(isLoading ? "Euer nächster Filmabend" : "Zeit für euren nächsten Filmabend",
                  systemImage: isLoading ? "calendar.badge.clock" : "calendar.badge.plus")
                .font(.title3.bold())
                .fixedSize(horizontal: false, vertical: true)
            Text(message)
                .font(.subheadline).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(displaySettings.metrics.cardPadding)
        .background(displaySettings.tintUltraSoftBackground,
                    in: RoundedRectangle(cornerRadius: displaySettings.posterCornerRadius))
    }

    private var message: String {
        if isLoading { return "Die kommenden Termine werden geladen." }
        if hasRefreshMessage { return "Im zuletzt verfügbaren Stand ist kein kommender Filmabend enthalten." }
        return "Schlagt einen Termin vor und freut euch auf den nächsten gemeinsamen Film."
    }
}

import Foundation
internal import SwiftUI

struct MovieNightSchedulingFormView: View {
    @ObservedObject var model: MovieNightSchedulingFormModel
    let onClose: () -> Void
    let onSuccess: (MovieNightPlanningOutcome) -> Void
    @EnvironmentObject private var displaySettings: DisplaySettings
    @State private var showsCloseConfirmation = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                MovieNightSchedulingSummaryView(model: model)
                if let issue = model.currentIssue { Text(issue).font(.callout) }
                if let result = model.outcome {
                    Text(result.message).font(.callout)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("movieNight.scheduling.feedback")
                }
                if model.needsStorageRetry {
                    Text("Die Speicherung ist noch nicht bestätigt. Speicherung prüfen verwendet genau denselben Auftrag. Möglicherweise bereits gesicherte Arbeit bleibt auch beim Schließen erhalten.")
                        .font(.callout).fixedSize(horizontal: false, vertical: true)
                }
            }
            .appSectionReadableWidth(maximum: 760)
            .padding(16)
        }
        .background(Color(.systemGroupedBackground))
        .accessibilityIdentifier("movieNight.scheduling.form")
        .safeAreaInset(edge: .bottom, spacing: 0) { confirmationBar }
        .navigationBarBackButtonHidden()
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Abbrechen", action: requestClose).disabled(model.isSaving)
                    .accessibilityIdentifier("movieNight.scheduling.cancel")
            }
        }
        .interactiveDismissDisabled(model.isSaving || model.needsStorageRetry)
        .background(MovieNightDismissalGuard(blocked: model.isSaving || model.needsStorageRetry,
            onAttempt: requestClose))
        .confirmationDialog("Bestätigung schließen?", isPresented: $showsCloseConfirmation, titleVisibility: .visible) {
            Button("Schließen", action: onClose)
            Button("Weiter prüfen", role: .cancel) {}
        } message: {
            Text("Die Speicherung ist noch nicht bestätigt. Bereits angenommene Arbeit wird durch Schließen nicht zurückgenommen.")
        }
        .fontDesign(displaySettings.preferredFontDesign)
        .tint(displaySettings.tintColor)
    }

    private var confirmationBar: some View {
        Button {
            Task {
                guard let result = await model.save(), model.isCurrent, model.isComplete else { return }
                onSuccess(result)
            }
        } label: {
            VStack(spacing: 4) {
                if model.isSaving { ProgressView().accessibilityLabel("Festlegung wird gesichert") }
                Text(model.isSaving ? "Wird gesichert" : (model.needsStorageRetry ? "Speicherung prüfen" : model.title))
                    .font(.headline).multilineTextAlignment(.center)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: 44)
        }
        .appearancePrimaryAction(displaySettings).disabled(!model.canSave)
        .accessibilityIdentifier("movieNight.scheduling.confirm")
        .padding(.horizontal, 16).padding(.vertical, 8)
        .appSectionReadableWidth(maximum: 760)
        .movieNightBarSurface()
    }

    private func requestClose() {
        guard !model.isSaving else { return }
        if model.needsStorageRetry { showsCloseConfirmation = true }
        else { onClose() }
    }
}

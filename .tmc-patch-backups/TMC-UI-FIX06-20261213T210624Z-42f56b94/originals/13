internal import SwiftUI

struct MovieNightEditFormView: View {
    @ObservedObject var model: MovieNightEditFormModel
    @EnvironmentObject private var displaySettings: DisplaySettings
    @State private var showsDiscard = false
    let onClose: () -> Void
    let onSuccess: (MovieNightPlanningOutcome) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                MovieNightEditFieldsView(model: model)
                if model.requiresReview { MovieNightEditConflictView(model: model) }
                else if let issue = model.currentIssue { Text(issue).font(.callout) }
                if let message = model.message {
                    Text(message).font(.callout).fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("movieNight.edit.feedback")
                }
            }
            .appSectionReadableWidth(maximum: 760)
            .padding(16)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color(.systemGroupedBackground))
        .safeAreaInset(edge: .bottom, spacing: 0) { saveBar }
        .navigationBarBackButtonHidden()
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Abbrechen", action: requestClose).disabled(model.isSaving)
                    .accessibilityIdentifier("movieNight.edit.cancel")
            }
        }
        .interactiveDismissDisabled(model.isSaving || model.hasChanges || model.needsStorageRetry)
        .background(MovieNightDismissalGuard(blocked: model.isSaving || model.hasChanges || model.needsStorageRetry, onAttempt: requestClose))
        .confirmationDialog("Eingaben verwerfen?", isPresented: $showsDiscard, titleVisibility: .visible) {
            Button("Eingaben verwerfen", role: .destructive, action: onClose)
            Button("Weiter bearbeiten", role: .cancel) {}
        } message: {
            Text(model.needsStorageRetry
                ? "Die Speicherung ist noch nicht bestätigt. Möglicherweise bereits gesicherte Arbeit bleibt erhalten. Schließen nimmt sie nicht zurück."
                : "Die Änderungen in diesem Formular wurden noch nicht übernommen.")
        }
        .fontDesign(displaySettings.preferredFontDesign)
        .tint(displaySettings.tintColor)
        .accessibilityIdentifier("movieNight.edit.form")
    }

    private var saveBar: some View {
        Button {
            Task {
                guard let result = await model.save(), model.isComplete, model.isCurrent else { return }
                onSuccess(result)
            }
        } label: {
            VStack(spacing: 4) {
                if model.isSaving { ProgressView().accessibilityLabel("Änderungen werden gesichert") }
                Text(model.isSaving ? "Wird gesichert" : (model.needsStorageRetry ? "Speicherung prüfen" : "Speichern"))
                    .font(.headline).multilineTextAlignment(.center)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.borderedProminent)
        .disabled(!model.canSave)
        .accessibilityIdentifier("movieNight.edit.save")
        .padding(.horizontal, 16).padding(.vertical, 8)
        .appSectionReadableWidth(maximum: 760)
        .movieNightBarSurface()
    }

    private func requestClose() {
        guard !model.isSaving else { return }
        if model.hasChanges || model.needsStorageRetry { showsDiscard = true }
        else { onClose() }
    }
}

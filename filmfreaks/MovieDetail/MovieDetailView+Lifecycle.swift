//
//  MovieDetailView+Lifecycle.swift
//  filmfreaks
//
//  Created by Marc Fechner on 06.02.26.
//

internal import SwiftUI

extension MovieDetailView {

    func handleOnAppear() {
        activatePersonalInfoEditor()
        guard let target = personalInfoEditor.target,
              let current = personalInfoEditor.currentMovie(for: target) else { return }
        // Onboarding: zählt, wie oft die Detailansicht geöffnet wurde (pro Gruppe)
        OnboardingProgress.incrementDetailOpenCount(
            forGroupId: current.groupId ?? target.context.groupId, defaults: ratingUIDefaults
        )
        if current.tmdbId != nil {
            Task { await loadDetails(target: target) }
        }
    }

    func activatePersonalInfoEditor() {
        personalInfoEditor.appear(movie: $movie, isBacklog: isBacklog, store: movieStore)
    }

    func handleWatchProvidersRegionChange() {
        guard let target = personalInfoEditor.target,
              personalInfoEditor.currentMovie(for: target)?.tmdbId != nil else { return }
        Task { await reloadWatchProvidersOnly(target: target) }
    }

    // MARK: - Options

    var locationOptions: [String] {
        var options: [String] = []

        func appendUnique(_ value: String) {
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return }
            if !options.contains(trimmed) {
                options.append(trimmed)
            }
        }

        appendUnique("Heimkino")
        appendUnique("Kino")

        for name in userStore.users.map({ $0.name }) {
            appendUnique(name)
        }

        return options
    }

    var suggestedByOptions: [String] {
        userStore.users.map { $0.name }
    }
}

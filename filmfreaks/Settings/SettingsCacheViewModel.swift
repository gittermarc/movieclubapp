import Foundation
import Combine

/// Each visible Settings surface has independent publication rights.
@MainActor
final class SettingsCacheViewModel: ObservableObject {
    @Published private(set) var measurement: SettingsCacheMeasurement?
    @Published private(set) var isLoading = false
    @Published private(set) var isClearing = false
    @Published private(set) var clearCompletion: UUID?

    private let service: SettingsCacheService
    private var lifecycle: UUID?
    private var request = UUID()
    private var observation: UUID?
    private var task: Task<Void, Never>?

    init(service: SettingsCacheService) {
        self.service = service
    }

    @discardableResult
    func appear() -> Task<Void, Never>? {
        guard lifecycle == nil else { return task }
        lifecycle = UUID()
        clearCompletion = nil
        observation = service.observe { [weak self] didClear in
            guard let self else { return }
            if didClear { self.clearCompletion = UUID() }
            self.refresh()
        }
        return refresh()
    }

    func disappear() {
        lifecycle = nil
        request = UUID()
        task?.cancel()
        task = nil
        if let observation { service.stopObserving(observation) }
        observation = nil
        isLoading = false
        measurement = nil
    }

    @discardableResult
    func refresh() -> Task<Void, Never>? {
        guard let lifecycle else { return nil }
        request = UUID()
        task?.cancel()
        task = nil
        measurement = nil
        isClearing = service.isClearing
        isLoading = !isClearing
        guard !isClearing else { return nil }
        let request = request
        let generation = service.generation
        let service = service
        guard let pending = service.beginMeasurement() else {
            isLoading = false
            return nil
        }
        task = Task { [weak self] in
            let result = await service.result(for: pending)
            guard let self, !Task.isCancelled,
                  self.lifecycle == lifecycle, self.request == request,
                  service.generation == generation, !service.isClearing else { return }
            self.measurement = result ?? .init(bytes: 0, status: .failed, failedReads: 1)
            self.isLoading = false
            self.task = nil
        }
        return task
    }

    @discardableResult
    func clear() -> Bool {
        guard lifecycle != nil else { return false }
        return service.startClear()
    }

    var sizeText: String {
        if isClearing { return "Wird bereinigt" }
        if isLoading { return "Wird ermittelt" }
        guard let measurement else { return "—" }
        switch measurement.status {
        case .failed: return "Nicht verfügbar"
        case .complete: return formattedBytes(measurement.bytes)
        case .partial: return "Mindestens \(formattedBytes(measurement.bytes))"
        }
    }

    var measurementNote: String? {
        guard !isClearing, !isLoading, let measurement else { return nil }
        switch measurement.status {
        case .complete: return nil
        case .partial:
            return "Nur teilweise ermittelt. Einige Cachedateien konnten nicht gelesen werden."
        case .failed:
            return "Die Cachegröße konnte nicht ermittelt werden. Bitte erneut versuchen."
        }
    }

    private func formattedBytes(_ bytes: Int) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useBytes, .useKB, .useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(bytes))
    }
}

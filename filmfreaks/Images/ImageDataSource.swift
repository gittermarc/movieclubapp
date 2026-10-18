import Foundation

/// Local sources inject bytes without a URLSession. They never enable the
/// default network source in tests or previews.
nonisolated struct ImageDataSource: Sendable {
    let requiresLiveServices: Bool
    let load: @Sendable (URL) async throws -> Data

    static let live = ImageDataSource(requiresLiveServices: true) { url in
        guard DataSafetyRuntime.allowsLiveServices else {
            throw DataSafetyIsolationError.liveServiceDisabled
        }
        var request = URLRequest(url: url)
        request.cachePolicy = .returnCacheDataElseLoad
        request.timeoutInterval = 30
        let (data, response) = try await URLSession.shared.data(for: request)
        if let response = response as? HTTPURLResponse, !(200...299).contains(response.statusCode) {
            throw URLError(.badServerResponse)
        }
        return data
    }

    static func local(_ load: @escaping @Sendable (URL) async throws -> Data) -> ImageDataSource {
        ImageDataSource(requiresLiveServices: false, load: load)
    }

    func checkAccess() throws {
        if requiresLiveServices, !DataSafetyRuntime.allowsLiveServices {
            throw DataSafetyIsolationError.liveServiceDisabled
        }
    }
}

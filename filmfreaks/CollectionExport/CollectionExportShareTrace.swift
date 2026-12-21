/// Only fixed stages in a live Debug run. Never include a path, data,
/// selection, activity identifier or system error description.
@MainActor
enum CollectionExportShareTrace: String {
    case saveRequested, shareRequested, savePresented, saveBindingClosed
    case readAccepted, readDenied, completed, cancelled, failed
    case sourceLost, accessWithdrawn, removed

    func record() {
        #if DEBUG
        if DataSafetyRuntime.allowsLiveServices {
            print("[TMC-Export] \(rawValue)")
        }
        #endif
    }
}

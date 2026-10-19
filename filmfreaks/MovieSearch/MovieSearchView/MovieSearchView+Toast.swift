internal import SwiftUI

extension MovieSearchView {
    func showConfirmation(_ text: String, context: MovieSearchActionContext) {
        guard accepts(context) else { return }
        let id = UUID()
        toastID = id
        toastMessage = text
        withAnimation(accessibility.reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.8)) { showToast = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            guard accepts(context), toastID == id else { return }
            withAnimation(accessibility.reduceMotion ? nil : .easeOut(duration: 0.25)) { showToast = false }
        }
    }
}

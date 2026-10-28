import Foundation

extension FilmfreaksLiveAppEnvironment {
    func installReminderOpeningAdmission() {
        let owner = movieNightReminders
        MovieNightReminderNotificationAdmission.shared.permitsForeground = { [weak owner] context, title, body in
            guard let owner, owner.permitsReminderPresentation(context),
                  let choices = try? owner.preferences.snapshot(),
                  let message = choices.first(where: { $0.key == context.payload.key })?.evidence?.message else {
                return false
            }
            let expected = MovieNightReminderRequest(payload: context.payload, fireDate: .distantFuture, message: message)
            return title == message.title && body == expected.body
        }
    }
}

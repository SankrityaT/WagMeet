import UserNotifications
import WagCore

/// Asks the phone to nudge you at the times you picked. Nothing leaves the phone, and nothing
/// here ever tells you off for staying in.
enum ReminderKeeper {
    private static let mark = "walk."

    /// What your dog would say, one for each day. Anyone can read a lock screen, so it's only ever this.
    static func words(_ name: String, _ day: Int) -> (title: String, body: String) {
        let lines = [
            ("\(name) is staring at the door", "It might be time."),
            ("\(name) heard the word walk", "Nobody said it. But still."),
            ("\(name) has brought you a shoe", "Wrong shoe. Right idea."),
            ("\(name) checked the weather", "It's perfect. It's always perfect."),
            ("\(name) is ready", "\(name) has been ready for hours."),
            ("\(name) is sitting very nicely", "Quite near the leash, by coincidence."),
            ("\(name) sighed at you", "It was a long one."),
        ]
        return lines[((day - 1) % lines.count + lines.count) % lines.count]
    }

    static func update(_ wag: Wag, isDemo: Bool) {
        guard !isDemo else { return }
        let centre = UNUserNotificationCenter.current()
        centre.removePendingNotificationRequests(withIdentifiers: (1...7).flatMap { day in [0, 1].map { "\(mark)\(day).\($0)" } } + [mark + "shots"])
        guard let name = wag.dog?.name else { return }
        if wag.reminders.shots, let shots = wag.dog?.shots {
            let content = UNMutableNotificationContent()
            (content.title, content.body) = ("\(name) has a vet thing coming up", "Shots are due this month. Maybe don't say it out loud.")
            content.sound = .default
            let when = DateComponents(calendar: Calendar(identifier: .gregorian), year: shots.year, month: shots.month, day: 1, hour: 10)
            centre.add(UNNotificationRequest(identifier: mark + "shots", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
        }
        for (index, minute) in [wag.reminders.morning, wag.reminders.evening].enumerated() {
            guard let minute else { continue }
            for day in wag.reminders.days {
                let content = UNMutableNotificationContent()
                (content.title, content.body) = words(name, day + index * 3)
                content.sound = .default
                let when = DateComponents(hour: minute / 60, minute: minute % 60, weekday: day)
                centre.add(UNNotificationRequest(identifier: "\(mark)\(day).\(index)", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: true)))
            }
        }
    }

    /// True if the phone will let us. Asks the first time.
    static func mayRemind() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }
}

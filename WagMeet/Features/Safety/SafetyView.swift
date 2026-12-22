import DogKit
import SwiftUI

enum Support {
    static var email: String? { Bundle.main.wagSetting("WagContactEmail") }

    /// A report is an email the person can read before it goes. It says only what they can see.
    static func report(_ friend: Friend) -> URL? {
        mail("Report from WagMeet", "I'd like to report a problem with \(friend.tag.name) (\(friend.tag.plainSummary)).\n\nWhat happened:\n")
    }

    static func mail(_ subject: String, _ body: String = "") -> URL? {
        guard let email else { return nil }
        var parts = URLComponents()
        parts.scheme = "mailto"
        parts.path = email
        parts.queryItems = [URLQueryItem(name: "subject", value: subject), URLQueryItem(name: "body", value: body)]
        return parts.url
    }
}

/// How it works, in plain words. Everything you can change is in Settings.
struct SafetyView: View {
    @Environment(AppModel.self) private var model
    @State private var isChoosing = false

    private var headline: String {
        let count = model.audience.count
        return count == 0 ? "Nobody can see you" : "\(count.of("friend")) can see walks"
    }

    var body: some View {
        Page(title: "Safety") {
            Headline(title: headline, words: model.audience.isEmpty ? "Your walks stay on this phone." : "Nobody else can see you, find you or message you.")
            Rows {
                Button { isChoosing = true } label: { LinkRow(icon: "eye", title: "Who sees walks", value: model.audience.isEmpty ? "Nobody" : model.audience.count.of("friend")) }.buttonStyle(.row)
                QuietToggle()
            }
            Rows {
                fact("mappin.slash", "No location, ever", "You type the park's name. We never ask where you are.")
                fact("person.2.slash", "No strangers", "No search, no nearby list, no swiping. Dogs join your pack when you meet in person.")
                fact("photo.badge.exclamationmark", "No photos, no typing", "Dogs are drawn and hellos are ready-made, so there's nothing to leak and nothing nasty to receive.")
                fact("lock.fill", "Sealed before it leaves", "Our server passes on an envelope it can't open, then deletes it. It does see the internet address of the phone that sent it.")
                fact("person.crop.circle.badge.xmark", "No account", "No name, email or phone number. Nothing here is tied to you.")
            }
            Text("If someone makes you feel unsafe, leave, and call your local emergency number.").font(.wagSmall).foregroundStyle(Tone.soft)
        }
        .sheet(isPresented: $isChoosing) { AudienceSheet() }
    }

    private func fact(_ icon: String, _ title: String, _ words: String) -> some View {
        LinkRow(icon: icon, title: title, detail: words, goes: false).accessibilityElement(children: .combine)
    }
}

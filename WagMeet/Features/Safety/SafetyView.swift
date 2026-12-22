import DogKit
import SwiftUI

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
            Headline(title: headline, words: model.audience.isEmpty ? "Your walks stay on this \(Here.phone)." : "Nobody else can see you, find you or message you.")
            Rows {
                Button { isChoosing = true } label: { LinkRow(icon: "eye", title: "Who sees walks", value: model.audience.isEmpty ? "Nobody" : model.audience.count.of("friend")) }.buttonStyle(.row)
                QuietToggle()
            }
            Rows {
                fact("mappin.slash", "Never asks where you are", "You type the park's name yourself, and only the friends you pick see it.")
                fact("person.2.slash", "No strangers", "No search, no nearby list, no swiping. Dogs join your pack when you meet in person.")
                fact("photo.badge.exclamationmark", "No photos, no typing", "Dogs are drawn and hellos are ready-made. There's no photo to leak and no message to put up with.")
                fact("lock.fill", "Sealed before it leaves", "Our server passes on an envelope it can't open, then deletes it. It does see the internet address of the phone that sent it.")
                fact("person.crop.circle.badge.xmark", "No account", "No name, email or phone number, so there's no profile of you to find.")
            }
            Rows {
                NavigationLink { RulesView() } label: { LinkRow(icon: "list.bullet", title: "Park rules", detail: "What everyone agrees to before sniffing") }.buttonStyle(.row)
            }
            Text("If someone makes you feel unsafe, leave, and call your local emergency number.").font(.wagSmall).foregroundStyle(Tone.soft)
        }
        .sheet(isPresented: $isChoosing) { AudienceSheet() }
    }

    private func fact(_ icon: String, _ title: String, _ words: String) -> some View {
        LinkRow(icon: icon, title: title, detail: words, goes: false).accessibilityElement(children: .combine)
    }
}

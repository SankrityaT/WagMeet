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

struct SafetyView: View {
    @Environment(AppModel.self) private var model
    @State private var isErasing = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(headline).font(.wagTitle).minimumScaleFactor(0.6).foregroundStyle(Tone.ink).accessibilityAddTraits(.isHeader)
                QuietToggle()
                NavigationLink { AudienceList() } label: { LinkRow(icon: "eye", title: "Who sees walks", detail: model.wag.audience.isEmpty ? "Nobody" : model.wag.audience.names) }
                    .buttonStyle(.press)

                fact("mappin.slash", "No location, ever", "WagMeet never asks where you are. You type the park's name, and only walk buddies see it.")
                fact("person.2.slash", "No strangers", "There's no search, no nearby list and no swiping. A dog joins your pack only when you sniff them in person.")
                fact("photo.badge.exclamationmark", "No photos, no typing", "Dogs are drawn and hellos are ready-made, so there's nothing to leak and nothing nasty to receive.")
                fact("lock", "Sealed before it leaves", "Walks are locked on your phone and opened on theirs. Our server passes on an envelope it can't read, then deletes it. It does see the internet address of the phone that sent it.")
                fact("person.crop.circle.badge.xmark", "No account", "No name, email or phone number. Nothing here is tied to you.")

                if !model.wag.blocked.isEmpty {
                    Button("Unblock \(model.wag.blocked.count) \(model.wag.blocked.count == 1 ? "dog" : "dogs")") { model.change { $0.unblockEveryone() } }
                        .buttonStyle(.pill(.quiet))
                }
                if let mail = Support.mail("Help with WagMeet") {
                    Link(destination: mail) { LinkRow(icon: "envelope", title: "Get help", detail: "Write to a person") }.buttonStyle(.press)
                }
                Text("If someone makes you feel unsafe, leave, and call your local emergency number.").font(.wagSmall).foregroundStyle(Tone.soft)
                Button("Delete everything") { isErasing = true }.buttonStyle(.pill(.danger)).padding(.top, 8)
            }
            .padding(20)
            .readable()
        }
        .background(Tone.paper)
        .navigationTitle("Safety")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Delete everything?", isPresented: $isErasing, titleVisibility: .visible) {
            Button("Delete everything", role: .destructive) { Task { await model.eraseEverything() } }
        } message: { Text("\(model.dogName), the pack and the diary go for good, and anything waiting for friends is taken back, or runs out within hours if you have no signal. This can't be undone.") }
    }

    private var headline: String {
        model.wag.audience.isEmpty ? "Nobody can see you" : "\(model.wag.audience.count) \(model.wag.audience.count == 1 ? "friend" : "friends") can see walks"
    }

    private func fact(_ icon: String, _ title: String, _ words: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon).font(.system(size: 20, weight: .semibold)).frame(width: 30).foregroundStyle(Tone.ink).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.wagName).foregroundStyle(Tone.ink)
                Text(words).font(.wagBody).foregroundStyle(Tone.soft)
            }
        }
        .accessibilityElement(children: .combine)
        .padding(.vertical, 4)
    }
}

private struct AudienceList: View {
    var body: some View { AudienceSheet().toolbar(.hidden, for: .navigationBar) }
}

struct LinkRow: View {
    let icon: String
    let title: String
    var detail: String?

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.system(size: 20, weight: .semibold)).frame(width: 30).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.wagName)
                if let detail { Text(detail).font(.wagSmall).foregroundStyle(Tone.soft) }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.wagSmall).foregroundStyle(Tone.soft).accessibilityHidden(true)
        }
        .foregroundStyle(Tone.ink)
        .padding(18)
        .background(Tone.card, in: .rect(cornerRadius: 26))
        .contentShape(.rect(cornerRadius: 26))
    }
}

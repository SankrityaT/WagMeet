import DogKit
import SwiftUI

/// How to reach a person. Always by email, because there is no account to write back to.
enum Support {
    static var email: String? { Bundle.main.wagSetting("WagContactEmail") ?? standIn("hello@example.com") }
    /// The same page the App Store links to.
    static var policy: URL? { (Bundle.main.wagSetting("WagPrivacyPage") ?? standIn("example.com/privacy")).flatMap { URL(string: "https://\($0)") } }

    /// Screens opened for pictures and tests show what a finished copy shows.
    private static func standIn(_ value: String) -> String? {
        #if DEBUG
        return ProcessInfo.processInfo.environment["WAG_DEMO"] == nil ? nil : value
        #else
        return nil
        #endif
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

/// Opens an email to us. If this phone can't, the address stays on screen to copy.
private struct MailButton: View {
    let title: String
    let subject: String
    var message = ""
    @Binding var hasNoMail: Bool
    var sent: () -> Void = {}
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button(title) {
            guard let mail = Support.mail(subject, message) else {
                hasNoMail = true
                return
            }
            openURL(mail) { opened in
                guard opened else { return withAnimation(.snappy) { hasNoMail = true } }
                sent()
            }
        }
        .buttonStyle(.pill)
    }
}

/// Our address, to copy. The way through on a phone with no email app.
private struct Address: View {
    let hasNoMail: Bool
    @State private var isCopied = false

    var body: some View {
        if let email = Support.email {
            VStack(alignment: .leading, spacing: Space.m) {
                if hasNoMail { Text("There's no email app on this \(Here.device), so write to us from anywhere you like.").font(.wagBody).foregroundStyle(Tone.soft) }
                Rows {
                    Button {
                        UIPasteboard.general.string = email
                        Haptics.shared.tap()
                        isCopied = true
                    } label: { LinkRow(icon: isCopied ? "checkmark" : "doc.on.doc", title: isCopied ? "Copied" : "Copy the address", detail: email, goes: false) }
                        .buttonStyle(.row)
                }
            }
        }
    }
}

struct HelpSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var hasNoMail = false

    var body: some View {
        Page(title: "Get help") {
            if let dog = model.wag.dog { Picture(size: .short, colour: Tone.sky) { DogPortrait(tag: dog) } }
            Headline(title: "Write to a person", words: "Stuck, worried, or something isn't right? Tell us and a person will read it.")
            Address(hasNoMail: hasNoMail)
        } footer: {
            MailButton(title: "Write an email", subject: "Help with WagMeet", hasNoMail: $hasNoMail) { dismiss() }
        }
        .closable { dismiss() }
    }
}

/// Tells us about somebody. It's an email they can read before it goes, and blocking comes with it.
struct ReportSheet: View {
    let friend: Friend
    /// Whether to block them too, once this has closed.
    var done: (Bool) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var reason: Reason?
    @State private var blocks = true
    @State private var hasNoMail = false

    private enum Reason: String, CaseIterable {
        case name = "A rude name", unsafe = "I felt unsafe", pretending = "Not who they said", other = "Something else"
    }

    var body: some View {
        Page(title: "Report \(friend.tag.name)") {
            Headline(title: "What happened?", words: "A person reads this. \(friend.tag.name)'s human isn't told.")
            Wrap { ForEach(Reason.allCases, id: \.self) { why in Chip(title: why.rawValue, isOn: reason == why) { reason = why } } }
            Rows {
                Toggle(isOn: $blocks) { RowWords(icon: "hand.raised.fill", title: "Block \(friend.tag.name) too", detail: "They leave your pack right away and can't be sniffed back in.") }
                    .tint(Tone.leaf)
                    .rowRoom()
            }
            if hasNoMail { Address(hasNoMail: true) }
            Text("If you're in danger, leave, and call your local emergency number.").font(.wagSmall).foregroundStyle(Tone.soft)
        } footer: {
            if hasNoMail {
                Button(blocks ? "Block \(friend.tag.name)" : "Done", action: finish).buttonStyle(.pill)
            } else {
                MailButton(title: "Write the report", subject: "Report from WagMeet", message: words, hasNoMail: $hasNoMail, sent: finish).disabled(reason == nil)
            }
        }
        .closable { dismiss() }
    }

    /// Only what they can see themselves.
    private var words: String {
        "I'd like to report \(friend.tag.name) (\(friend.tag.plainSummary)).\nWhy: \(reason?.rawValue ?? "")\n\nWhat happened:\n"
    }

    private func finish() {
        done(blocks)
        dismiss()
    }
}

/// What everyone agrees to before they can meet anyone.
struct RulesView: View {
    var body: some View {
        Page(title: "Park rules") {
            Headline(title: "Be good", words: "WagMeet is for meeting dogs, and the people on the other end of the leash.")
            Rows {
                rule("heart.fill", "Be kind", "To dogs, and to people.")
                rule("textformat", "Keep names clean", "No insults, nothing sexual, nobody's contact details.")
                rule("hand.raised.fill", "No means no", "If someone would rather not meet or share, leave it there.")
                rule("flag.fill", "Report and block", "Open the dog's tag and tap the three dots. Blocking works right away.")
            }
            Text("There is no room here for abuse or offensive names, and there are no second chances.").font(.wagSmall).foregroundStyle(Tone.soft)
        }
    }

    private func rule(_ icon: String, _ title: String, _ words: String) -> some View {
        LinkRow(icon: icon, title: title, detail: words, goes: false).accessibilityElement(children: .combine)
    }
}

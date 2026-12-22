import DogKit
import SwiftUI

/// Everything you can change, in one place.
struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var sheet: Sheet?
    @State private var question: Question?

    private enum Sheet: Identifiable { case park, audience, tag, help; var id: Self { self } }

    var body: some View {
        Page(title: "Settings") {
            Titled(title: "Walks") {
                Rows {
                    row("tree.fill", "Your park", model.wag.park ?? "Not named yet") { sheet = .park }
                    row("eye", "Who sees walks", model.audience.isEmpty ? "Nobody" : model.audience.count.of("friend")) { sheet = .audience }
                    QuietToggle()
                    NavigationLink { RemindersView() } label: { LinkRow(icon: "bell.fill", title: "Reminders", value: MeView.times(model.wag.reminders)) }.buttonStyle(.row)
                }
            }
            Titled(title: model.dogName) {
                Rows {
                    row("tag.fill", "On the tag", model.wag.dog?.age.word) { sheet = .tag }
                    Toggle(isOn: Binding(get: { model.wag.hasSeasons }, set: { on in
                        Haptics.shared.tap()
                        model.change { $0.hasSeasons = on }
                    })) { RowWords(icon: "snowflake", title: "Seasons in the park", detail: "Off means it's always summer") }
                        .tint(Tone.leaf)
                        .rowRoom()
                }
            }
            Titled(title: "Safety and help") {
                Rows {
                    NavigationLink { SafetyView() } label: { LinkRow(icon: "checkmark.shield.fill", title: "How WagMeet keeps you safe") }.buttonStyle(.row)
                    if !model.wag.blocked.isEmpty { row("nosign", "Blocked dogs", "\(model.wag.blocked.count)") { question = unblocking } }
                    if let phone = URL(string: UIApplication.openSettingsURLString) {
                        Link(destination: phone) { LinkRow(icon: Here.isPad ? "ipad" : "iphone", title: "\(Here.device) settings", detail: "Camera, notifications and the lock screen card") }.buttonStyle(.row)
                    }
                    NavigationLink { RulesView() } label: { LinkRow(icon: "list.bullet", title: "Park rules") }.buttonStyle(.row)
                    if let policy = Support.policy { Link(destination: policy) { LinkRow(icon: "hand.raised.fill", title: "Privacy policy") }.buttonStyle(.row) }
                    if Support.email != nil { row("envelope.fill", "Get help", "Write to us") { sheet = .help } }
                }
            }
            Titled(title: "Your things") {
                Rows {
                    ShareLink(item: WalkList(model.wag), preview: SharePreview("\(model.dogName)'s walks")) { LinkRow(icon: "square.and.arrow.up", title: "Export walks", detail: "A spreadsheet of your diary") }.buttonStyle(.row)
                    Button { question = erasing } label: { LinkRow(icon: "trash.fill", title: "Delete everything", colour: Tone.danger, goes: false) }.buttonStyle(.row)
                }
            }
            Text("WagMeet \(version). Set in Bagel Fat One and Figtree, both free under the SIL Open Font License.")
                .font(.wagTiny).foregroundStyle(Tone.soft).frame(maxWidth: .infinity).multilineTextAlignment(.center)
        }
        .sheet(item: $sheet) { sheet in
            switch sheet {
            case .park: ParkNameSheet()
            case .audience: AudienceSheet()
            case .tag: EditFactsSheet()
            case .help: HelpSheet()
            }
        }
        .asks($question)
    }

    private var unblocking: Question {
        Question(title: "Unblock \(model.wag.blocked.count.of("dog"))?", words: "They still won't see anything. You'd have to sniff them again in person.", yes: "Unblock", no: "Leave them blocked") {
            model.change { $0.unblockEveryone() }
        }
    }

    private var erasing: Question {
        Question(title: "Delete everything?", words: "\(model.dogName), the pack, the finds and the diary go for good. Anything waiting for friends is taken back, or runs out within hours if you have no signal. This can't be undone.", yes: "Delete everything", no: "Keep it all") {
            Task { await model.eraseEverything() }
        }
    }

    private var version: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "" }

    private func row(_ icon: String, _ title: String, _ value: String?, _ action: @escaping () -> Void) -> some View {
        Button {
            Haptics.shared.tap()
            action()
        } label: { LinkRow(icon: icon, title: title, value: value) }
            .buttonStyle(.row)
    }
}

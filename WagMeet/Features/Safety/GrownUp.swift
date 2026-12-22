@preconcurrency import DeclaredAgeRange
import DogKit
import SwiftUI

/// Meeting people is for adults. We ask Apple whether this person is one and keep a yes or a no,
/// never an age or a birthday.
struct GrownUpGate: View {
    var passed: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(\.requestAgeRange) private var requestAgeRange
    @State private var state = Step.ask
    @State private var isReading = false

    private enum Step { case ask, asking, cannotTell, notYet }

    var body: some View {
        Columns {
            // Short, so the button clears the tab bar.
            Picture(size: .short, colour: Tone.sky) {
                DogView(model.wag.dog ?? DogTag(name: "Luna", look: Breed.named("beagle").look), mood: state == .notYet ? .open : .happy)
                    .padding(.horizontal, Space.xl).padding(.vertical, Space.l)
            }
        } second: {
            Headline(title: state == .notYet ? "Not just yet" : "Sniffing is for grown-ups", words: words)
            switch state {
            case .ask, .asking:
                Rows {
                    Button { isReading = true } label: { LinkRow(icon: "list.bullet", title: "Park rules", detail: "Be kind, keep names clean, and no means no. Abuse isn't tolerated.") }.buttonStyle(.row)
                    if let policy = Support.policy { Link(destination: policy) { LinkRow(icon: "hand.raised.fill", title: "Privacy policy") }.buttonStyle(.row) }
                }
                Button("Agree and continue") { Task { await ask() } }.buttonStyle(.pill).disabled(state == .asking)
            case .cannotTell:
                Button("I'm 18 or older", action: pass).buttonStyle(.pill)
                Button("I'm not") { state = .notYet }.buttonStyle(.pill(.quiet))
            case .notYet: EmptyView()
            }
        }
        .sheet(isPresented: $isReading) { RulesSheet() }
    }

    private var words: String {
        switch state {
        case .ask, .asking: "Meeting other people through WagMeet is for adults only. Your \(Here.device) can confirm you're 18 or older without telling us your age."
        case .cannotTell: "Your \(Here.device) couldn't answer, so we'll take your word for it."
        case .notYet: "You can still walk, collect finds, dress up your dog and keep a pack from memory. Sniffing and sharing walks open up when you're 18."
        }
    }

    private func ask() async {
        state = .asking
        // Apple's action isn't marked Sendable yet. It is only ever used here, once at a time.
        nonisolated(unsafe) let request = requestAgeRange
        do {
            switch try await request(ageGates: 18) {
            case let .sharing(range): (range.lowerBound ?? 0) >= 18 ? pass() : (state = .notYet)
            // Not answering is not a yes.
            case .declinedSharing: state = .notYet
            @unknown default: state = .notYet
            }
        } catch {
            state = .cannotTell
        }
    }

    private func pass() {
        model.change { $0.isAdult = true }
        Haptics.shared.jingle()
        passed()
    }
}

private struct RulesSheet: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View { RulesView().closable { dismiss() } }
}

struct GrownUpSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Page(title: "") { GrownUpGate { dismiss() } }.closable { dismiss() }
    }
}

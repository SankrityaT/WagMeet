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

    private enum Step { case ask, asking, cannotTell, notYet }

    var body: some View {
        VStack(spacing: 18) {
            DogView(model.wag.dog?.look ?? Breed.named("beagle").look, mood: state == .notYet ? .open : .happy).frame(maxWidth: 240)
            VStack(spacing: 8) {
                Text(state == .notYet ? "Not just yet" : "Sniffing is for grown-ups").font(.wagHeading)
                Text(words).font(.wagBody).foregroundStyle(Tone.soft)
            }
            .multilineTextAlignment(.center)
            switch state {
            case .ask, .asking:
                Button("Continue") { Task { await ask() } }.buttonStyle(.pill(.ink)).disabled(state == .asking)
            case .cannotTell:
                Button("I'm 18 or older", action: pass).buttonStyle(.pill(.ink))
                Button("I'm not") { state = .notYet }.buttonStyle(.pill(.quiet))
            case .notYet: EmptyView()
            }
        }
        .foregroundStyle(Tone.ink)
        .padding(24)
        .readable(440)
    }

    private var words: String {
        switch state {
        case .ask, .asking: "Meeting other people through WagMeet is for adults only. Your iPhone can confirm you're 18 or older without telling us your age."
        case .cannotTell: "Your iPhone couldn't answer, so we'll take your word for it."
        case .notYet: "You can still draw dogs, keep a pack from memory and write your walk diary. Sniffing and sharing walks open up when you're 18."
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

struct GrownUpSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView { GrownUpGate { dismiss() }.padding(.top, 20) }
            .background(Tone.paper)
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
    }
}

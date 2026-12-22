import DogKit
import SwiftUI

/// Four steps, one frame: a picture, a line, and the way forward at the bottom.
struct OnboardingView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step: Step
    @State private var isForward = true
    @State private var tag: DogTag

    enum Step: Int, CaseIterable { case hello, draw, facts, promise }

    init(start: Step = .hello, tag: DogTag? = nil) {
        _step = State(initialValue: start)
        _tag = State(initialValue: tag ?? DogTag(name: "", look: Breed.named("beagle").look, plays: []))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                switch step {
                case .hello: hello.transition(turn)
                case .draw: MakerView(look: $tag.look, breed: $tag.breed, headline: "Who are you walking?", step: step.rawValue) { go(.facts) }.transition(turn)
                case .facts: facts.transition(turn)
                case .promise: promise.transition(turn)
                }
            }
            .background(Tone.paper)
            .toolbar {
                if step != .hello {
                    ToolbarItem(placement: .cancellationAction) { Button("Back", systemImage: "chevron.left") { go(Step(rawValue: step.rawValue - 1) ?? .hello) } }
                }
            }
        }
    }

    private var turn: AnyTransition { reduceMotion ? .opacity : .push(from: isForward ? .trailing : .leading) }

    private func go(_ next: Step) {
        Haptics.shared.tap()
        isForward = next.rawValue > step.rawValue
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(duration: 0.45, bounce: 0.1)) { step = next }
    }

    private var pills: some View { ProgressPills(count: Step.allCases.count, current: step.rawValue) }

    private var hello: some View {
        Page(title: "") {
            Picture(size: .tall) {
                GeometryReader { geo in
                    ZStack(alignment: .bottom) {
                        Scenery(sky: Sky(model.now), season: Season(model.now), horizon: geo.size.height * 0.42, unit: min(max(geo.size.width / 390, 0.8), 1.6))
                        Parade().padding(.bottom, geo.size.height * 0.06)
                    }
                }
            }
            Headline(title: "You know every dog at the park", words: "WagMeet remembers them, shows your friends when you're heading out, and keeps everything your dog brings home.")
        } footer: {
            pills
            Button("Start with yours") { go(.draw) }.buttonStyle(.pill)
        }
    }

    private var facts: some View {
        Page(title: "") {
            Headline(title: "What's on the tag?", words: "Friends see this when you meet. It never says who you are.")
            FactsForm(tag: $tag)
        } footer: {
            pills
            Button("Next") { go(.promise) }.buttonStyle(.pill).disabled(NameFilter.check(tag.name) != .ok)
        }
    }

    private var promise: some View {
        Page(title: "") {
            Picture { DogPortrait(tag: tag, wearing: [.bandana]) }
            Headline(title: "Three promises")
            Rows {
                line("mappin.slash", "No map of you", "We never ask where you are. Not once.")
                line("person.2.slash", "No strangers", "Nobody can find you here. Dogs join when you meet in person.")
                line("eye", "You pick who knows", "Every walk names exactly who can see it.")
            }
        } footer: {
            pills
            Button("Let's go") {
                guard var clean = tag.cleaned() else { return go(.facts) }
                clean.wearing = [.bandana]
                Haptics.shared.jingle()
                withAnimation(.snappy) {
                    model.change {
                        $0.dog = clean
                        $0.welcome(on: model.now)
                    }
                }
            }
            .buttonStyle(.pill)
        }
    }

    private func line(_ icon: String, _ title: String, _ words: String) -> some View {
        LinkRow(icon: icon, title: title, detail: words, goes: false).accessibilityElement(children: .combine)
    }
}

/// Everyone out for a trot.
private struct Parade: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let cast = ["corgi", "husky", "dachshund", "samoyed", "dalmatian", "shiba"]

    var body: some View {
        GeometryReader { geo in
            let dog = min(max(geo.size.width * 0.38, 118), 220), gap = dog * 1.02, lap = gap * CGFloat(cast.count)
            TimelineView(.animation(paused: reduceMotion)) { context in
                let t = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate
                ZStack(alignment: .bottomLeading) {
                    ForEach(Array(cast.enumerated()), id: \.offset) { i, id in
                        let x = (CGFloat(t * 62) + CGFloat(i) * gap).truncatingRemainder(dividingBy: lap) - gap
                        DogView(Breed.named(id).look, mood: .happy, trots: !reduceMotion, wearing: clothes(i), seed: i).frame(width: dog).offset(x: x)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            }
        }
        .accessibilityHidden(true)
    }

    private func clothes(_ i: Int) -> [Wear] { [[.bandana], [], [.beanie], [.flowerCrown], [], [.shades]][i] }
}

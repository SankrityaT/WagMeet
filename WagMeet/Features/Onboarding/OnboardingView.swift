import DogKit
import SwiftUI

struct OnboardingView: View {
    @Environment(AppModel.self) private var model
    @State private var step: Step
    @State private var tag: DogTag

    enum Step: Int { case hello, draw, facts, promise }

    init(start: Step = .hello, tag: DogTag? = nil) {
        _step = State(initialValue: start)
        _tag = State(initialValue: tag ?? DogTag(name: "", look: Breed.named("beagle").look, plays: []))
    }

    var body: some View {
        ZStack {
            switch step {
            case .hello: hello
            case .draw: MakerView(look: $tag.look, breed: $tag.breed) { go(.facts) }
            case .facts: facts
            case .promise: promise
            }
        }
        .transition(.opacity)
        .overlay(alignment: .topTrailing) {
            if step == .facts || step == .promise {
                Button("Back", systemImage: "chevron.left") { go(Step(rawValue: step.rawValue - 1) ?? .hello) }
                    .labelStyle(.iconOnly).font(.system(size: 17, weight: .bold)).foregroundStyle(Tone.ink)
                    .frame(width: 44, height: 44).glassEffect(.regular.interactive(), in: .circle).buttonStyle(.press)
                    .padding(.trailing, 18).padding(.top, 6)
            }
        }
    }

    private func go(_ next: Step) {
        Haptics.shared.tap()
        withAnimation(.snappy) { step = next }
    }

    private var hello: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(spacing: 0) {
                    ZStack(alignment: .topLeading) {
                        Scenery(sky: Sky(model.now), horizon: geo.size.height * 0.36, unit: min(max(geo.size.width / 390, 0.8), 2))
                        Text("You know every dog at the park")
                            .font(.display(46, .largeTitle)).minimumScaleFactor(0.5).lineLimit(4)
                            .foregroundStyle(Sky(model.now).colours.text)
                            .frame(maxWidth: 520, alignment: .leading)
                            .padding(.horizontal, 24).padding(.top, geo.safeAreaInsets.top + 24)
                            .accessibilityAddTraits(.isHeader)
                        Parade().frame(maxHeight: .infinity, alignment: .bottom).padding(.bottom, 44)
                    }
                    .frame(minHeight: geo.size.height * 0.66)
                    VStack(spacing: 18) {
                        Text("WagMeet remembers them, and tells your friends when you're heading out.").font(.wagBody).foregroundStyle(Tone.soft).multilineTextAlignment(.center)
                        Button("Start with yours") { go(.draw) }.buttonStyle(.pill)
                    }
                    .padding(24)
                    .readable(480)
                    .background(Tone.paper, in: .rect(topLeadingRadius: 32, topTrailingRadius: 32))
                    .padding(.top, -30)
                }
                .frame(minHeight: geo.size.height + geo.safeAreaInsets.top)
            }
            .scrollBounceBehavior(.basedOnSize)
            .ignoresSafeArea(edges: .top)
        }
        .background(Tone.paper)
    }

    private var facts: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                DogView(tag.look, mood: .happy, ribbon: tag.space == .needsSpace).frame(maxWidth: 200)
                FactsForm(tag: $tag)
            }
            .padding(20)
            .readable()
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            Button("Next") { go(.promise) }.buttonStyle(.pill(.ink)).disabled(NameFilter.check(tag.name) != .ok)
                .padding(.horizontal, 20).padding(.vertical, 12).readable().background(Tone.paper)
        }
        .background(Tone.paper)
    }

    private var promise: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                DogView(tag.look, pose: .portrait, mood: .happy).frame(maxWidth: 170).frame(maxWidth: .infinity)
                Text("Three promises").font(.wagTitle).accessibilityAddTraits(.isHeader)
                line("No map of you", "We never ask for your location. Not once.")
                line("No strangers", "Nobody can find you here. Dogs join your pack when you meet in person.")
                line("You pick who knows", "Every walk says exactly who can see it, and it's gone when you're home.")
            }
            .foregroundStyle(Tone.ink)
            .padding(24)
            .padding(.top, 20)
            .readable()
        }
        .safeAreaInset(edge: .bottom) {
            Button("Let's go") {
                guard let clean = tag.cleaned() else { return go(.facts) }
                Haptics.shared.jingle()
                withAnimation(.snappy) { model.change { $0.dog = clean } }
            }
            .buttonStyle(.pill).padding(.horizontal, 20).padding(.vertical, 12).readable().background(Tone.paper)
        }
        .background(Tone.paper)
    }

    private func line(_ title: String, _ words: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.wagHeading)
            Text(words).font(.wagBody).foregroundStyle(Tone.soft)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Everyone out for a trot.
private struct Parade: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let cast = ["corgi", "husky", "dachshund", "samoyed", "dalmatian", "shiba"]

    var body: some View {
        GeometryReader { geo in
            let dog = min(max(geo.size.width * 0.36, 118), 210), gap = dog * 1.02, lap = gap * CGFloat(cast.count)
            TimelineView(.animation(paused: reduceMotion)) { context in
                let t = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate
                ZStack(alignment: .bottomLeading) {
                    ForEach(Array(cast.enumerated()), id: \.offset) { i, id in
                        let x = (CGFloat(t * 62) + CGFloat(i) * gap).truncatingRemainder(dividingBy: lap) - gap
                        DogView(Breed.named(id).look, mood: .happy, trots: !reduceMotion, seed: i).frame(width: dog).offset(x: x)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            }
        }
        .frame(height: 190)
        .accessibilityHidden(true)
    }
}

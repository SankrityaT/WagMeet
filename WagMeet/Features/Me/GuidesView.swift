import DogKit
import SwiftUI

/// Seven seconds with the back of your hand on the ground.
struct PawCheckView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step: Step
    @State private var left: Int
    @State private var run: Task<Void, Never>?

    private enum Step { case ready, counting, ask, fine, hot }

    /// `stoppedAt` holds the count still, for a picture.
    init(stoppedAt: Int? = nil) {
        _step = State(initialValue: stoppedAt == nil ? .ready : .counting)
        _left = State(initialValue: stoppedAt ?? 7)
    }

    var body: some View {
        Page(title: "Paw check") {
            Picture { dial }
            Headline(title: title, words: words)
        } footer: {
            switch step {
            case .ready: Button("Start") { count() }.buttonStyle(.pill)
            case .counting: Button("Too hot, stop") { finish(.hot) }.buttonStyle(.pill(.quiet))
            case .ask:
                Button("Comfortable") { finish(.fine) }.buttonStyle(.pill(.quiet))
                Button("Too hot") { finish(.hot) }.buttonStyle(.pill(.quiet))
            case .fine, .hot: Button("Check again") { step = .ready }.buttonStyle(.pill(.quiet))
            }
        }
        .onDisappear { run?.cancel() }
    }

    private var colour: Color { step == .hot ? Tone.danger : Tone.leaf }

    private var dial: some View {
        ZStack {
            Circle().stroke(Tone.track, lineWidth: 18)
            Circle().trim(from: 0, to: step == .ready ? 0 : step == .counting ? CGFloat(7 - left) / 7 : 1)
                .stroke(colour, style: StrokeStyle(lineWidth: 18, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(reduceMotion ? nil : .linear(duration: step == .counting ? 1 : 0.2), value: left)
            if step == .counting {
                Text("\(left)").font(.display(96, .largeTitle)).contentTransition(.numericText(countsDown: true)).animation(.snappy, value: left)
            } else {
                Image(systemName: step == .hot ? "flame.fill" : step == .fine ? "checkmark" : "pawprint.fill").font(.system(size: 72, weight: .bold))
            }
        }
        .foregroundStyle(step == .hot ? Tone.danger : Tone.ink)
        .aspectRatio(1, contentMode: .fit)
        .padding(36)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(step == .counting ? "\(left) seconds left" : title)
    }

    private var title: String {
        switch step {
        case .ready: "Hand on the ground"
        case .counting: "Keep it there"
        case .ask: "How was that?"
        case .fine: "Good to go"
        case .hot: "Too hot for paws"
        }
    }
    private var words: String {
        switch step {
        case .ready: "Put the back of your hand flat on the pavement for seven seconds."
        case .counting: "Take it away if it hurts. That's an answer too."
        case .ask: "If it was too hot for you, it's too hot for them."
        case .fine: "Bring water, and check again if the sun gets higher."
        case .hot: "Stick to grass and shade, or go early or late when the ground has cooled."
        }
    }

    private func count() {
        left = 7
        step = .counting
        run = Task {
            while left > 0 {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled, step == .counting else { return }
                left -= 1
                Haptics.shared.tick()
            }
            finish(.ask)
        }
    }

    private func finish(_ next: Step) {
        run?.cancel()
        if next == .hot { Haptics.shared.no() } else { Haptics.shared.jingle() }
        withAnimation(.snappy) { step = next }
    }
}

/// How to introduce two dogs, one step at a time.
struct FirstHelloView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var index = 0

    private struct Step { let title: String, words: String, left: String, right: String?, gap: Double }
    private static let steps = [
        Step(title: "Ask first", words: "Call out before you're close: \u{201C}Is yours happy to say hi?\u{201D} A yellow ribbon on a leash means give them room.", left: "golden", right: nil, gap: 0),
        Step(title: "Pick neutral ground", words: "Somewhere neither dog thinks is theirs, with space to walk away.", left: "beagle", right: "pug", gap: 0.3),
        Step(title: "Keep leashes loose", words: "A tight leash tells a dog something's wrong. Let it hang in a curve, and don't let two leashes tangle.", left: "corgi", right: "shiba", gap: 0.24),
        Step(title: "Three seconds, then away", words: "Let them sniff, count to three, and call yours back. If both turn around for more, let them.", left: "shiba", right: "husky", gap: 0.13),
        Step(title: "Watch the whole dog", words: "Loose and wiggly is good. Stiff, staring, tucked tail or lip licking means it's time to go.", left: "dalmatian", right: nil, gap: 0),
        Step(title: "Walk side by side", words: "Still unsure? Walk the same way with a gap between you. It's the easiest hello there is.", left: "dachshund", right: "poodle", gap: 0.28),
    ]

    var body: some View {
        let step = Self.steps[index]
        Page(title: "First hellos") {
            Picture { scene(step) }
            Headline(title: step.title, words: step.words)
            if index == Self.steps.count - 1 {
                Text("Worried about how your dog reacts? A qualified trainer or behaviorist can help.").font(.wagSmall).foregroundStyle(Tone.soft)
            }
        } footer: {
            ProgressPills(count: Self.steps.count, current: index)
            HStack(spacing: Space.s) {
                if index > 0 { Button("Back") { turn(-1) }.buttonStyle(.pill(.quiet)) }
                Button(index == Self.steps.count - 1 ? "Done" : "Next") { index == Self.steps.count - 1 ? dismiss() : turn(1) }.buttonStyle(.pill)
            }
        }
    }

    private func turn(_ by: Int) {
        Haptics.shared.tap()
        withAnimation(.snappy) { index += by }
    }

    private func scene(_ step: Step) -> some View {
        GeometryReader { geo in
            let size = geo.size, unit = min(size.width / 390, size.height / 330), dog = min(200 * unit, size.height * 0.62)
            // The last one is two dogs going the same way.
            let isTogether = index == Self.steps.count - 1
            ZStack {
                Scenery(sky: Sky(model.now), season: model.season, horizon: size.height * 0.38, unit: unit)
                DogView(Breed.named(step.left).look, mood: .happy, gaze: CGPoint(x: 9, y: 0), ribbon: index == 0, seed: index)
                    .frame(width: dog)
                    .position(x: size.width * (step.right == nil ? 0.5 : 0.5 - step.gap), y: size.height * 0.88 - dog * 0.352)
                if let right = step.right {
                    DogView(Breed.named(right).look, facing: isTogether ? .right : .left, seed: index + 3)
                        .frame(width: dog * 0.94)
                        .position(x: size.width * (0.5 + step.gap), y: size.height * 0.86 - dog * 0.33)
                }
            }
            .id(index)
            .transition(.opacity)
        }
        .accessibilityHidden(true)
    }
}

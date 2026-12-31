import CoreMotion
import DogKit
import SwiftUI

/// A dog you've met, as a tag on your collar.
struct TagView: View {
    let id: Friend.ID
    var goSniff: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var question: Question?
    @State private var isAsking = false
    @State private var isNaming = false
    @State private var isReporting = false
    /// Set by the report, and done once it's out of the way.
    @State private var isBlocking = false
    @State private var said: WalkNote.Hello?

    private var friend: Friend? { model.wag.friends.first { $0.id == id } }

    var body: some View {
        Page(title: "") {
            if let friend {
                Picture(size: .tall) {
                    GeometryReader { geo in
                        HangingTag(tag: friend.tag, size: min(geo.size.width * 0.64, geo.size.height * 0.68))
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    }
                }
                about(friend)
                if friend.isWalkBuddy, !model.wag.isQuiet, model.sharing != .notSetUp { hellos(friend) }
                if !friend.hasSniffed {
                    Text("This tag is only on your \(Here.phone). \(friend.tag.name)'s human doesn't know about it, so nothing is shared.")
                        .font(.wagBody).foregroundStyle(Tone.soft)
                    Button("Sniff to make it official") { dismiss(); goSniff() }.buttonStyle(.pill)
                }
            }
        }
        .toolbar { ToolbarItem(placement: .topBarTrailing) { menu } }
        .asks($question)
        .sheet(isPresented: $isAsking) { GrownUpSheet() }
        .sheet(isPresented: $isNaming) { if let friend { HumanSheet(friend: friend) } }
        .sheet(isPresented: $isReporting) { if isBlocking { remove(blocking: true) } } content: { if let friend { ReportSheet(friend: friend) { isBlocking = $0 } } }
    }

    private var menu: some View {
        Menu("More", systemImage: "ellipsis") {
            if let friend {
                if friend.hasSniffed {
                    Button("Report", systemImage: "flag") { isReporting = true }
                    Button("Block", systemImage: "hand.raised", role: .destructive) {
                        question = Question(title: "Block \(friend.tag.name)?", words: "They leave your pack, can't see your walks, and can't be sniffed back in. They aren't told.", yes: "Block \(friend.tag.name)", no: "Never mind") { remove(blocking: true) }
                    }
                }
                Button("Forget", systemImage: "trash", role: .destructive) { remove(blocking: false) }
            }
        }
    }

    private func remove(blocking: Bool) {
        guard let friend else { return }
        Haptics.shared.off()
        dismiss()
        model.remove(friend, blocking: blocking)
    }

    private func about(_ friend: Friend) -> some View {
        let count = model.wag.walkCount(with: friend.id)
        return Rows {
            if friend.hasSniffed { buddy(friend) }
            Button { isNaming = true } label: { LinkRow(icon: "person.fill", title: "\(friend.tag.name)'s human", value: friend.human ?? "Add a name") }.buttonStyle(.row)
            if friend.hasSniffed, let shots = friend.tag.shots {
                LinkRow(icon: "cross.case.fill", title: shots.words(model.now), detail: "\(friend.human ?? "\(friend.tag.name)'s human") says so. WagMeet hasn't checked.", goes: false)
                    .accessibilityElement(children: .combine)
            }
            LinkRow(icon: "calendar", title: count == 0 ? "No walks together yet" : count.of("walk") + " together", detail: met(friend), goes: false)
        }
    }

    private func met(_ friend: Friend) -> String {
        let day = friend.metOn.dayWord(model.now)
        let place = friend.metAt.map { " at \($0)" } ?? ""
        return friend.hasSniffed ? "Met\(place), \(day)" : "Added from memory, \(day)"
    }

    private func buddy(_ friend: Friend) -> some View {
        Toggle(isOn: Binding(get: { friend.isWalkBuddy }, set: { on in
            guard model.wag.isAdult else { isAsking = true; return }
            on ? Haptics.shared.jingle() : Haptics.shared.off()
            model.change { $0.setWalkBuddy(friend.id, on) }
        })) { RowWords(icon: friend.isWalkBuddy ? "eye" : "eye.slash", title: "Walk buddies", detail: buddyWords(friend)) }
            .tint(Tone.leaf)
            .rowRoom()
    }

    private func buddyWords(_ friend: Friend) -> String {
        guard friend.isWalkBuddy else { return "\(friend.tag.name) can't see your walks" }
        if model.sharing == .notSetUp { return "Ready for when sharing is switched on. Nothing is sent yet." }
        return "\(friend.tag.name) sees your walks. You'll see theirs once they switch you on too."
    }

    private var helloWords: String {
        if said == nil { return "They'll see it next time they open WagMeet." }
        if model.isSending { return "Sending" }
        return model.sharing == .trouble ? "Not sent yet. We'll keep trying while WagMeet is open." : "Sent. They'll see it next time they open WagMeet."
    }

    private func hellos(_ friend: Friend) -> some View {
        Card {
            CardTitle(title: "Say hello")
            Wrap {
                ForEach(WalkNote.Hello.allCases, id: \.self) { hello in
                    Chip(title: hello.word, isOn: said == hello) {
                        said = hello
                        Haptics.shared.jingle()
                        model.say(hello, to: friend)
                    }
                }
            }
            Text(helloWords).font(.wagSmall).foregroundStyle(Tone.soft)
        }
    }
}

/// What the dog's person is called. For you, because everyone forgets.
struct HumanSheet: View {
    let friend: Friend
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""

    var body: some View {
        Page(title: "\(friend.tag.name)'s human") {
            Headline(title: "Who's that again?", words: "Just a first name, for you. It stays on this \(Here.phone), and they never see it.")
            Field(title: "Name", hint: "Priya", text: $name, focuses: true, submit: save)
        } footer: {
            Button("Save", action: save).buttonStyle(.pill)
        }
        .closable { dismiss() }
        .presentationDetents([.medium, .large])
        .onAppear { name = friend.human ?? "" }
        .onChange(of: name) { if name.count > Friend.maxHuman { name = String(name.prefix(Friend.maxHuman)) } }
    }

    private func save() {
        model.change { $0.setHuman(name, of: friend.id) }
        dismiss()
    }
}

/// The tag itself. Tilt the phone or drag to catch the light; tap to turn it over.
struct HangingTag: View {
    let tag: DogTag
    let size: CGFloat
    @State private var turns = 0
    @State private var drag = CGSize.zero
    @State private var tilt = TiltSource()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var lean: CGPoint {
        if drag != .zero { return CGPoint(x: min(max(drag.width / size, -1), 1), y: min(max(drag.height / size, -1), 1)) }
        return reduceMotion ? .zero : tilt.lean
    }

    var body: some View {
        VStack(spacing: -size * 0.05) {
            CollarBand(colour: Color(tag.look.collar)).frame(height: size * 0.42)
            TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { context in
                let swing = reduceMotion ? 0 : 2.6 * sin(context.date.timeIntervalSinceReferenceDate * 1.5)
                VStack(spacing: -size * 0.045) {
                    Circle().strokeBorder(Color(RGB(0xC7D2CC)), lineWidth: size * 0.028)
                        .frame(width: size * 0.21, height: size * 0.21)
                        .zIndex(1)
                    coin
                }
                .rotationEffect(.degrees(swing), anchor: .top)
            }
            .padding(.top, -size * 0.17)
        }
        .onAppear { if !reduceMotion { tilt.start() } }
        .onDisappear { tilt.stop() }
    }

    private var coin: some View {
        Button(action: turn) {
            ZStack {
                front.modifier(Side(isBack: false, turns: Double(turns)))
                back.modifier(Side(isBack: true, turns: Double(turns)))
            }
            .frame(width: size, height: size)
            .rotation3DEffect(.degrees(-lean.y * 14), axis: (1, 0, 0), perspective: 0.5)
            .rotation3DEffect(.degrees(lean.x * 18), axis: (0, 1, 0), perspective: 0.5)
            .contentShape(.circle)
        }
        .buttonStyle(PressStyle(scale: 0.98))
        .simultaneousGesture(DragGesture(minimumDistance: 12).onChanged { drag = $0.translation }
            .onEnded { _ in withAnimation(.spring(duration: 0.7, bounce: 0.4)) { drag = .zero } })
        // Both faces are always there for the eye to swing between. Read out once, not twice.
        .accessibilityRepresentation {
            Button("\(tag.name)'s tag. \(facts.joined(separator: ". ")).", action: turn)
        }
    }

    private func turn() {
        Haptics.shared.tap()
        withAnimation(reduceMotion ? .easeOut(duration: 0.15) : .spring(duration: 0.8, bounce: 0.35)) { turns += 1 }
    }

    private var brass: some View {
        ZStack {
            Circle().fill(Color(RGB(0xD9AE3A)))
            Circle().inset(by: size * 0.024).fill(Color(RGB(0xF3CF45)))
            // The light stays put while the tag moves under it.
            Rectangle().fill(.white.opacity(0.36)).frame(width: size * 0.27, height: size * 1.5)
                .rotationEffect(.degrees(18)).offset(x: lean.x * size * 0.42 - size * 0.06)
                .mask { Circle().inset(by: size * 0.024) }
            Circle().inset(by: size * 0.066).strokeBorder(Color(RGB(0xD9AE3A)), lineWidth: size * 0.009)
        }
    }

    private var front: some View {
        ZStack {
            brass
            VStack(spacing: size * 0.005) {
                DogView(tag, pose: .portrait, mood: .happy)
                    .frame(width: size * 0.5)
                    .frame(height: size * 0.56, alignment: .top)
                    // Cut off at the shoulders, with room above for a hat.
                    .mask { Rectangle().padding(.top, -size * 0.14) }
                Text(tag.name).font(.custom("Figtree-ExtraBold", fixedSize: size * 0.125)).tracking(size * -0.0025)
                    .lineLimit(1).minimumScaleFactor(0.45).frame(width: size * 0.66)
            }
            .offset(y: size * 0.005)
        }
        .foregroundStyle(Tone.onBall)
    }

    private var back: some View {
        ZStack {
            brass
            VStack(spacing: size * 0.02) {
                ForEach(facts, id: \.self) { Text($0).font(.custom("Figtree-Bold", fixedSize: size * 0.058)).lineLimit(2).minimumScaleFactor(0.7) }
            }
            .multilineTextAlignment(.center)
            .frame(width: size * 0.68)
        }
        .foregroundStyle(Tone.onBall)
    }

    private var facts: [String] {
        var lines = [tag.plainSummary, tag.space.word, tag.treats.word]
        let plays = DogTag.Play.allCases.filter(tag.plays.contains).map(\.word)
        if !plays.isEmpty { lines.insert(plays.joined(separator: ", "), at: 1) }
        if let shots = tag.shots { lines.append(shots.words(.now)) }
        return lines
    }

    /// Shows one face of the coin and hides it once it has turned away.
    private struct Side: ViewModifier, Animatable {
        let isBack: Bool
        var turns: Double
        nonisolated var animatableData: Double {
            get { turns }
            set { turns = newValue }
        }

        func body(content: Content) -> some View {
            let angle = turns * 180 + (isBack ? 180 : 0)
            content
                .opacity(cos(angle * .pi / 180) >= 0 ? 1 : 0)
                .rotation3DEffect(.degrees(angle), axis: (0, 1, 0), perspective: 0.5)
        }
    }
}

struct CollarBand: View {
    let colour: Color

    var body: some View {
        Canvas { canvas, size in
            func line(_ y: Double) -> Path {
                Path { $0.move(to: CGPoint(x: -10, y: y)); $0.addQuadCurve(to: CGPoint(x: size.width + 10, y: y), control: CGPoint(x: size.width / 2, y: y + size.height * 0.62)) }
            }
            canvas.stroke(line(size.height * 0.3), with: .color(colour), lineWidth: size.height * 0.36)
            for y in [0.17, 0.43] {
                canvas.stroke(line(size.height * y), with: .color(.white.opacity(0.5)), style: StrokeStyle(lineWidth: 2.5, dash: [11, 8]))
            }
        }
        .padding(.horizontal, -400)
        .accessibilityHidden(true)
    }
}

/// How the phone is leaning, measured from however it was being held at first.
@Observable
final class TiltSource {
    private(set) var lean = CGPoint.zero
    @ObservationIgnored private let manager = CMMotionManager()
    @ObservationIgnored private var start: (roll: Double, pitch: Double)?

    func start(_ rate: Double = 1 / 30) {
        guard manager.isDeviceMotionAvailable, !manager.isDeviceMotionActive else { return }
        start = nil
        manager.deviceMotionUpdateInterval = rate
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let motion else { return }
            let roll = motion.attitude.roll, pitch = motion.attitude.pitch
            MainActor.assumeIsolated { self?.update(roll, pitch) }
        }
    }

    func stop() { manager.stopDeviceMotionUpdates() }

    private func update(_ roll: Double, _ pitch: Double) {
        let zero = start ?? (roll, pitch)
        start = zero
        let aim = CGPoint(x: min(max((roll - zero.roll) / 0.5, -1), 1), y: min(max((pitch - zero.pitch) / 0.5, -1), 1))
        lean = CGPoint(x: lean.x + (aim.x - lean.x) * 0.18, y: lean.y + (aim.y - lean.y) * 0.18)
    }
}

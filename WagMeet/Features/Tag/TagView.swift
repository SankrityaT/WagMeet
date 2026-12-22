import CoreMotion
import DogKit
import SwiftUI

/// A dog you've met, as a tag on your collar.
struct TagView: View {
    let id: Friend.ID
    var goSniff: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var isBlocking = false
    @State private var isForgetting = false
    @State private var isAsking = false
    @State private var said: WalkNote.Hello?

    private var friend: Friend? { model.wag.friends.first { $0.id == id } }

    var body: some View {
        GeometryReader { geo in
            let isWide = geo.size.width > geo.size.height && geo.size.width > 640
            ScrollView {
                if let friend {
                    let layout = isWide ? AnyLayout(HStackLayout(alignment: .center, spacing: 12)) : AnyLayout(VStackLayout(spacing: 22))
                    layout {
                        HangingTag(tag: friend.tag, size: min(geo.size.width * (isWide ? 0.42 : 0.8), geo.size.height * (isWide ? 0.7 : 0.42), 400))
                            .frame(maxWidth: .infinity)
                        details(friend).padding(.horizontal, 22).readable(480)
                    }
                    .padding(.bottom, 28)
                    .frame(minHeight: geo.size.height, alignment: isWide ? .center : .top)
                }
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(Tone.pine.ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .navigationBarBackButtonHidden()
        .toolbar {
            ToolbarItem(placement: .topBarLeading) { Button("Close", systemImage: "xmark") { dismiss() } }
            ToolbarItem(placement: .topBarTrailing) { menu }
        }
        .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
        .confirmationDialog("Block \(friend?.tag.name ?? "this dog")?", isPresented: $isBlocking, titleVisibility: .visible) {
            Button("Block", role: .destructive) { remove(blocking: true) }
        } message: { Text("They leave your pack, can't see your walks, and can't be sniffed back in. They aren't told.") }
        .confirmationDialog("Forget \(friend?.tag.name ?? "this dog")?", isPresented: $isForgetting, titleVisibility: .visible) {
            Button("Forget", role: .destructive) { remove(blocking: false) }
        } message: { Text("Their tag and your shared diary notes go. They aren't told.") }
        .sheet(isPresented: $isAsking) { GrownUpSheet() }
    }

    private var menu: some View {
        Menu("More", systemImage: "ellipsis") {
            if let friend, friend.hasSniffed {
                if let mail = Support.report(friend) { Link(destination: mail) { Label("Report a problem", systemImage: "flag") } }
                Button("Block", systemImage: "hand.raised", role: .destructive) { isBlocking = true }
            }
            Button("Forget", systemImage: "trash", role: .destructive) { isForgetting = true }
        }
    }

    private func remove(blocking: Bool) {
        guard let friend else { return }
        Haptics.shared.off()
        dismiss()
        model.remove(friend, blocking: blocking)
    }

    @ViewBuilder private func details(_ friend: Friend) -> some View {
        VStack(spacing: 18) {
            VStack(spacing: 5) {
                Text(friend.metAt.map { "Met at \($0)" } ?? "\(friend.tag.name), from memory").font(.wagHeading)
                Text(when(friend)).font(.wagBody).foregroundStyle(Tone.soft)
            }
            .multilineTextAlignment(.center)

            if friend.hasSniffed {
                buddy(friend)
                if friend.isWalkBuddy, !model.wag.isQuiet { hellos(friend) }
            } else {
                Text("This tag is only on your phone. \(friend.tag.name)'s human doesn't know about it, so nothing is shared.")
                    .font(.wagBody).foregroundStyle(Tone.soft).multilineTextAlignment(.center)
                Button("Sniff to make it official") { dismiss(); goSniff() }.buttonStyle(.pill)
            }
        }
        .foregroundStyle(Tone.ink)
    }

    private func when(_ friend: Friend) -> String {
        let count = model.wag.walkCount(with: friend.id)
        let met = friend.metOn.formatted(.dateTime.day().month(.wide))
        return count == 0 ? met : "\(met). \(count) \(count == 1 ? "walk" : "walks") together."
    }

    private func buddy(_ friend: Friend) -> some View {
        Toggle(isOn: Binding(get: { friend.isWalkBuddy }, set: { on in
            guard model.wag.isAdult else { isAsking = true; return }
            on ? Haptics.shared.jingle() : Haptics.shared.off()
            model.change { $0.setWalkBuddy(friend.id, on) }
        })) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Walk buddies").font(.wagName)
                Text(friend.isWalkBuddy ? "\(friend.tag.name) sees your walks. You'll see theirs once they switch you on too." : "\(friend.tag.name) can't see your walks.")
                    .font(.wagSmall).foregroundStyle(Tone.soft)
            }
        }
        .tint(Tone.meadow)
        .padding(18)
        .background(Tone.card, in: .rect(cornerRadius: 26))
        .animation(.snappy, value: friend.isWalkBuddy)
    }

    private func hellos(_ friend: Friend) -> some View {
        Choices(title: said == nil ? "Send a hello" : "Sent. They'll see it next time they open WagMeet.") {
            Wrap {
                ForEach(WalkNote.Hello.allCases, id: \.self) { hello in
                    Chip(title: hello.word, isOn: said == hello) {
                        said = hello
                        Haptics.shared.jingle()
                        model.say(hello, to: friend)
                    }
                }
            }
        }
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
                DogView(tag.look, pose: .portrait, mood: .happy, ribbon: tag.space == .needsSpace)
                    .frame(width: size * 0.5)
                    .frame(height: size * 0.56, alignment: .top)
                    .clipped()
                Text(tag.name).font(.custom("BagelFatOne-Regular", fixedSize: size * 0.145))
                    .lineLimit(1).minimumScaleFactor(0.45).frame(width: size * 0.66)
            }
            .offset(y: size * 0.005)
        }
        .foregroundStyle(Tone.onBright)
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
        .foregroundStyle(Tone.onBright)
    }

    private var facts: [String] {
        var lines = [tag.plainSummary, tag.space.word, tag.treats.word]
        let plays = DogTag.Play.allCases.filter(tag.plays.contains).map(\.word)
        if !plays.isEmpty { lines.insert(plays.joined(separator: ", "), at: 1) }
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

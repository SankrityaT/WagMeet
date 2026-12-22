import AVFoundation
import DogKit
import SwiftUI

/// Two phones, two dogs. Each scans the other's tag, straight from screen to camera.
struct SniffView: View {
    @Environment(AppModel.self) private var model
    @State private var side = Side.show
    @State private var met: Met?
    @State private var trouble: String?
    @State private var canSee: Bool?
    var openPack: () -> Void

    enum Side: String, CaseIterable { case show = "Show mine", scan = "Sniff theirs" }
    struct Met: Identifiable { let id: Friend.ID; let tag: DogTag; let isNew: Bool }

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                Group {
                    if !model.wag.isAdult {
                        GrownUpGate {}
                    } else if let met {
                        MetView(met: met, mine: model.wag.dog, openPack: openPack) { withAnimation(.snappy) { self.met = nil; side = .show } }
                    } else {
                        sniffing(room: geo.size)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: geo.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background {
            ZStack {
                model.wag.isAdult ? Tone.ball : Tone.paper
                if model.wag.isAdult { ScentRings() }
            }
            .ignoresSafeArea()
        }
        .animation(.spring(duration: 0.5, bounce: 0.2), value: met?.id)
    }

    private func sniffing(room: CGSize) -> some View {
        VStack(spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text(side == .show ? "Hold noses together" : "Find their tag").font(.wagTitle).minimumScaleFactor(0.6).lineLimit(2)
                Text(side == .show ? "Let your friend scan \(model.dogName)'s tag, then scan theirs." : "Point at the square on their screen.").font(.wagStrong)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            let square = min(room.width - 48, room.height * 0.52, 420)
            Group {
                if side == .show { mine } else { theirs }
            }
            .frame(width: square, height: square)
            .clipShape(.rect(cornerRadius: 36))

            if let trouble { Text(trouble).font(.wagStrong).multilineTextAlignment(.center).transition(.opacity) }

            HStack(spacing: 6) {
                ForEach(Side.allCases, id: \.self) { option in
                    Button {
                        Haptics.shared.tap()
                        withAnimation(.snappy) { side = option; trouble = nil }
                    } label: {
                        Text(option.rawValue).font(.wagStrong).minimumScaleFactor(0.7).lineLimit(2)
                            .foregroundStyle(side == option ? Tone.ball : Tone.onBright)
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .background(side == option ? Tone.onBright : .clear, in: .capsule)
                            .contentShape(.capsule)
                    }
                    .buttonStyle(.press)
                    .accessibilityAddTraits(side == option ? .isSelected : [])
                }
            }
            .padding(5)
            .background(.white.opacity(0.55), in: .capsule)

            Text("This goes from screen to camera. Nothing is sent to us, and it has no names, numbers or places, only what's on \(model.dogName)'s tag.")
                .font(.wagSmall).multilineTextAlignment(.center)
        }
        .foregroundStyle(Tone.onBright)
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
        .readable(520)
    }

    @ViewBuilder private var mine: some View {
        if let sniff = model.mySniff(), let code = try? sniff.code() {
            QRCode(text: code)
                .padding(18)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.white)
                .accessibilityLabel("\(model.dogName)'s tag, ready to scan")
        }
    }

    private var theirs: some View {
        ZStack {
            Tone.pine
            if canSee == true, TagCamera.isPossible {
                TagCamera(found: found)
            } else {
                VStack(spacing: 14) {
                    Image(systemName: "nose").font(.system(size: 44, weight: .bold))
                    Text(canSee == false ? "WagMeet needs the camera to sniff. You can allow it in Settings." : TagCamera.isPossible ? "One second" : "This device can't scan tags, but it can show one.")
                        .font(.wagStrong).multilineTextAlignment(.center)
                    if canSee == false, let settings = URL(string: UIApplication.openSettingsURLString) {
                        Link("Open Settings", destination: settings).font(.wagButton).foregroundStyle(Tone.ball)
                    }
                }
                .foregroundStyle(.white)
                .padding(24)
            }
        }
        .task { canSee = TagCamera.isPossible ? await AVCaptureDevice.requestAccess(for: .video) : nil }
    }

    private func found(_ code: String) {
        guard met == nil else { return }
        do {
            let sniff = try Sniff.read(code, me: model.publicKey)
            // One match by name is almost surely the dog they added from memory.
            let known = model.wag.remembered(like: sniff.tag)
            switch model.change({ $0.meet(sniff, at: $0.park, on: model.now, insteadOf: known.count == 1 ? known[0].id : nil) }) {
            case let .new(id):
                Haptics.shared.sniff()
                met = Met(id: id, tag: sniff.tag, isNew: true)
            case let .again(id):
                Haptics.shared.sniff()
                met = Met(id: id, tag: sniff.tag, isNew: false)
            case .blocked: say("You've blocked this dog. You can undo that in Safety.")
            }
        } catch let error as Sniff.Trouble {
            switch error {
            case .notWagMeet: say("That's not a dog tag.")
            case .newerVersion: say("Their WagMeet is newer. Update yours to sniff them.")
            case .unreadable: say("Couldn't read that tag. Try again.")
            case .yourself: say("That's \(model.dogName)! Swap phones.")
            }
        } catch { say("Couldn't read that tag. Try again.") }
    }

    private func say(_ words: String) {
        Haptics.shared.no()
        withAnimation { trouble = words }
    }
}

/// Nose to nose.
struct MetView: View {
    let met: SniffView.Met
    let mine: DogTag?
    var openPack: () -> Void
    var showMine: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isClose = false

    private var friend: Friend? { model.wag.friends.first { $0.id == met.id } }

    var body: some View {
        VStack(spacing: 20) {
            Text(met.isNew ? "\(mine?.name ?? "Your dog") met \(met.tag.name)" : "\(met.tag.name) again!")
                .font(.wagTitle).minimumScaleFactor(0.5).lineLimit(3)
                .frame(maxWidth: .infinity, alignment: .leading)
                .foregroundStyle(Tone.onBright)

            HStack(alignment: .bottom, spacing: -54) {
                sniffer(mine ?? met.tag, .right, 0)
                sniffer(met.tag, .left, 1)
            }
            .padding(.horizontal, -12)
            .frame(maxWidth: 460)

            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(met.tag.name).font(.wagHeading)
                    Text(summary).font(.wagBody).foregroundStyle(Tone.soft)
                }
                Toggle(isOn: Binding(get: { friend?.isWalkBuddy ?? false }, set: { on in
                    on ? Haptics.shared.jingle() : Haptics.shared.off()
                    model.change { $0.setWalkBuddy(met.id, on) }
                })) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Walk buddies").font(.wagName)
                        Text("See each other's walks. Off until you both choose it.").font(.wagSmall).foregroundStyle(Tone.soft)
                    }
                }
                .tint(Tone.meadow)
                VStack(spacing: 8) {
                    Button("Now show them \(mine?.name ?? "yours")", action: showMine).buttonStyle(.pill(.ink))
                    Button("See the pack", action: openPack).buttonStyle(.pill(.quiet))
                }
            }
            .foregroundStyle(Tone.ink)
            .padding(20)
            .background(Tone.paper, in: .rect(cornerRadius: 32))
        }
        .padding(18)
        .readable(520)
        .onAppear { withAnimation(reduceMotion ? nil : .spring(duration: 0.9, bounce: 0.35)) { isClose = true } }
    }

    private var summary: String {
        let plays = DogTag.Play.allCases.filter(met.tag.plays.contains).map { $0.word.lowercased() }
        return [met.tag.plainSummary + ".", plays.isEmpty ? nil : "Loves \(plays.formatted(.list(type: .and)))." , met.tag.space.word + ".", met.tag.treats.word + "."].compactMap(\.self).joined(separator: " ")
    }

    private func sniffer(_ tag: DogTag, _ facing: DogView.Facing, _ seed: Int) -> some View {
        DogView(tag.look, mood: .happy, facing: facing, gaze: CGPoint(x: 12, y: 2), ribbon: tag.space == .needsSpace, seed: seed)
            .modifier(Nuzzle(direction: facing == .right ? 1 : -1, delay: seed == 0 ? 0 : 0.7, isOn: !reduceMotion))
            .offset(x: isClose ? 0 : facing == .right ? -260 : 260)
    }
}

private struct Nuzzle: ViewModifier {
    let direction: CGFloat
    let delay: Double
    let isOn: Bool

    func body(content: Content) -> some View {
        content.keyframeAnimator(initialValue: 0.0, repeating: isOn) { view, x in view.offset(x: x * direction) } keyframes: { _ in
            KeyframeTrack {
                LinearKeyframe(0, duration: delay + 0.01)
                CubicKeyframe(6, duration: 0.28)
                CubicKeyframe(2, duration: 0.18)
                CubicKeyframe(7, duration: 0.18)
                CubicKeyframe(-2, duration: 0.4)
                LinearKeyframe(0, duration: 1.5 - delay)
            }
        }
    }
}

/// Scent, spreading.
struct ScentRings: View {
    @Environment(\.accessibilityReduceMotion) private var lessMotion
    @Environment(\.dogsHoldStill) private var holdStill
    private var reduceMotion: Bool { lessMotion || holdStill }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { context in
            Canvas { canvas, size in
                let t = reduceMotion ? 0.4 : context.date.timeIntervalSinceReferenceDate / 5
                let reach = max(size.width, size.height) * 0.62
                for i in 0..<4 {
                    let p = (t + Double(i) / 4).truncatingRemainder(dividingBy: 1), r = 30 + reach * p
                    canvas.stroke(Path(ellipseIn: CGRect(x: size.width / 2 - r, y: size.height * 0.42 - r, width: r * 2, height: r * 2)),
                                  with: .color(Color(RGB(0xC3D92B)).opacity(min(p * 5, 1) * (1 - p))), lineWidth: 26)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

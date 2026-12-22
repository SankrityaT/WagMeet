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

    enum Side: CaseIterable { case show, scan }
    struct Met: Identifiable { let id: Friend.ID; let tag: DogTag; let isNew: Bool }

    var body: some View {
        NavigationStack {
            TabPage(title: "Sniff", subtitle: model.wag.isAdult ? "Swap tags with a dog you've just met" : nil, width: 980) {
                if model.wag.isAdult { sniffing } else { GrownUpGate {} }
            }
        }
        .sheet(item: $met) { met in MetView(met: met, mine: model.wag.dog) { withAnimation(.snappy) { side = .show } } }
    }

    private var sniffing: some View {
        Columns {
            Pick("Whose tag", Side.allCases, choice: $side) { $0 == .show ? "Show \(model.dogName)'s" : "Sniff theirs" }
                .onChange(of: side) { trouble = nil }
            Group { if side == .show { mine } else { theirs } }
                .frame(maxWidth: 420)
                .frame(maxWidth: .infinity)
            if let trouble { Text(trouble).font(.wagStrong).foregroundStyle(Tone.danger).frame(maxWidth: .infinity, alignment: .leading).transition(.opacity) }
        } second: {
            HStack(alignment: .top, spacing: Space.m) {
                Image(systemName: "lock.fill").font(.system(size: 16, weight: .semibold)).frame(width: 24).accessibilityHidden(true)
                Text(side == .show ? "Straight from screen to camera. Nothing is sent anywhere, and it only holds what's on \(model.dogName)'s tag." : "Point at the square on their screen. The camera only looks for dog tags, and nothing is recorded.")
                    .font(.wagSmall)
            }
            .foregroundStyle(Tone.soft)
            Rows {
                NavigationLink { FirstHelloView() } label: { LinkRow(icon: "hands.clap.fill", title: "First hellos", detail: "How to introduce two dogs") }.buttonStyle(.row)
            }
        }
    }

    @ViewBuilder private var mine: some View {
        if let dog = model.wag.dog, let sniff = model.mySniff(), let code = try? sniff.code() {
            VStack(spacing: 0) {
                DogView(dog, pose: .peeking, mood: .happy).frame(width: 128).padding(.top, 26).padding(.bottom, -44).zIndex(0)
                QRCode(text: code)
                    .aspectRatio(1, contentMode: .fit)
                    .padding(Space.l)
                    .background(.white, in: .rect(cornerRadius: Corner.small))
                    .padding(.horizontal, 28)
                    .padding(.bottom, 28)
                    .zIndex(1)
                    .accessibilityLabel("\(model.dogName)'s tag, ready to scan")
            }
            .frame(maxWidth: .infinity)
            .background(Tone.sunk)
            .clipShape(.rect(cornerRadius: Corner.large))
        }
    }

    private var theirs: some View {
        ZStack {
            Color(RGB(0x14281F))
            if canSee == true, TagCamera.isPossible {
                TagCamera(found: found)
                Finder().padding(44).accessibilityHidden(true)
            } else {
                VStack(spacing: 14) {
                    Image(systemName: "nose.fill").font(.system(size: 44, weight: .bold))
                    Text(canSee == false ? "WagMeet needs the camera to sniff. You can allow it in Settings." : TagCamera.isPossible ? "One second" : "This device can't scan tags, but it can show one.")
                        .font(.wagStrong).multilineTextAlignment(.center)
                    if canSee == false, let settings = URL(string: UIApplication.openSettingsURLString) {
                        Link("Open Settings", destination: settings).buttonStyle(.pill).padding(.horizontal, Space.page)
                    }
                }
                .foregroundStyle(.white)
                .padding(Space.page)
            }
        }
        .aspectRatio(0.92, contentMode: .fit)
        .clipShape(.rect(cornerRadius: Corner.large))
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
            case .blocked: say("You've blocked this dog. You can undo that in Settings.")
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

/// Four corners to aim with.
private struct Finder: View {
    var body: some View {
        Canvas { canvas, size in
            let reach = min(size.width, size.height) * 0.16, r = 18.0
            for (x, y) in [(0.0, 0.0), (1, 0), (1, 1), (0, 1)] {
                var corner = canvas
                corner.translateBy(x: x * size.width, y: y * size.height)
                corner.scaleBy(x: x == 0 ? 1 : -1, y: y == 0 ? 1 : -1)
                var path = Path()
                path.move(to: CGPoint(x: 0, y: reach))
                path.addLine(to: CGPoint(x: 0, y: r))
                path.addQuadCurve(to: CGPoint(x: r, y: 0), control: .zero)
                path.addLine(to: CGPoint(x: reach, y: 0))
                corner.stroke(path, with: .color(Tone.ball), style: StrokeStyle(lineWidth: 5, lineCap: .round))
            }
        }
    }
}

/// Nose to nose.
struct MetView: View {
    let met: SniffView.Met
    let mine: DogTag?
    var showMine: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isClose = false
    @State private var isNaming = false

    private var friend: Friend? { model.wag.friends.first { $0.id == met.id } }

    var body: some View {
        Page(title: "") {
            Picture {
                ZStack(alignment: .bottom) {
                    Rings(colour: Tone.ball, centre: UnitPoint(x: 0.5, y: 0.55))
                    HStack(alignment: .bottom, spacing: -44) {
                        sniffer(mine ?? met.tag, .right, 0)
                        sniffer(met.tag, .left, 1)
                    }
                    .frame(maxWidth: 420)
                    .padding(.horizontal, Space.s)
                    .padding(.bottom, Space.page)
                }
            }
            Headline(title: met.isNew ? "\(mine?.name ?? "Your dog") met \(met.tag.name)" : "\(met.tag.name) again!", words: summary)
            Rows {
                Toggle(isOn: Binding(get: { friend?.isWalkBuddy ?? false }, set: { on in
                    on ? Haptics.shared.jingle() : Haptics.shared.off()
                    model.change { $0.setWalkBuddy(met.id, on) }
                })) { RowWords(icon: "eye", title: "Walk buddies", detail: "See each other's walks. Off until you both choose it.") }
                    .tint(Tone.leaf)
                    .rowRoom()
                Button { isNaming = true } label: { LinkRow(icon: "person.fill", title: "\(met.tag.name)'s human", value: friend?.human ?? "Add a name") }.buttonStyle(.row)
            }
        } footer: {
            if met.isNew {
                Button("Now show them \(mine?.name ?? "yours")") { showMine(); dismiss() }.buttonStyle(.pill)
            } else {
                Button("Done") { dismiss() }.buttonStyle(.pill)
            }
        }
        .closable { dismiss() }
        .sheet(isPresented: $isNaming) { if let friend { HumanSheet(friend: friend) } }
        .onAppear { withAnimation(reduceMotion ? nil : .spring(duration: 0.9, bounce: 0.35)) { isClose = true } }
    }

    private var summary: String {
        let plays = DogTag.Play.allCases.filter(met.tag.plays.contains).map(\.loved)
        return [met.tag.plainSummary + ".", plays.isEmpty ? nil : "Loves \(plays.formatted(.list(type: .and)))." , met.tag.space.word + ".", met.tag.treats.word + ".", met.tag.shots.map { $0.words(model.now) + ", they say." }].compactMap(\.self).joined(separator: " ")
    }

    private func sniffer(_ tag: DogTag, _ facing: DogView.Facing, _ seed: Int) -> some View {
        DogView(tag, mood: .happy, facing: facing, gaze: CGPoint(x: 12, y: 2), seed: seed)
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

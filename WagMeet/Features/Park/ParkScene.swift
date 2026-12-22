import DogKit
import SwiftUI

/// Your dog, whoever is there, and whoever is coming, placed in the park.
struct ParkScene: View {
    let mine: DogTag
    let here: [Friend]
    let coming: [Friend]
    let isWalking: Bool
    let sky: Sky
    /// Space the title needs at the top.
    let headroom: CGFloat
    @Binding var picked: Friend.ID?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isTrotting = false

    /// Places on the grass: across, down from the horizon, and which way to look.
    private static let spots: [(x: Double, y: Double, facing: DogView.Facing)] = [
        (0.40, 0.50, .right), (0.79, 0.56, .left), (0.50, 0.10, .right), (0.85, 0.25, .left), (0.17, 0.27, .right), (0.68, 0.30, .left),
    ]

    private var shown: [(friend: Friend, isHere: Bool)] {
        Array((here.map { ($0, true) } + coming.map { ($0, false) }).prefix(Self.spots.count))
    }

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let unit = min(max(min(size.width / 390, size.height / 520), 0.62), 2.3)
            let horizon = max(headroom + 58 * unit, size.height * 0.4)
            let grass = max(size.height - horizon, 60)

            ZStack(alignment: .topLeading) {
                Scenery(sky: sky, horizon: horizon, unit: unit)

                ForEach(Array(shown.enumerated()).sorted { Self.spots[$0.offset].y < Self.spots[$1.offset].y }, id: \.element.friend.id) { index, item in
                    let spot = Self.spots[index]
                    let width = (78 + 104 * spot.y) * unit
                    let feet = CGPoint(x: size.width * spot.x, y: horizon + grass * spot.y)
                    Button {
                        Haptics.shared.tap()
                        picked = picked == item.friend.id ? nil : item.friend.id
                    } label: {
                        DogView(item.friend.tag.look, mood: picked == item.friend.id ? .happy : .open, facing: spot.facing,
                                ribbon: item.friend.tag.space == .needsSpace, seed: index + 1)
                            .frame(width: width)
                            .opacity(item.isHere ? 1 : 0.55)
                    }
                    .buttonStyle(.press)
                    .position(x: feet.x, y: feet.y - width * 0.352)
                    .accessibilityLabel(item.isHere ? "\(item.friend.tag.name) is here" : "\(item.friend.tag.name) is coming")
                    .transition(.scale(scale: 0.6, anchor: .bottom).combined(with: .opacity))
                }

                if here.count >= 2 { BouncingBall(from: 0.47 * size.width, to: 0.66 * size.width, floor: horizon + grass * 0.54, unit: unit) }

                myDog(size: size, horizon: horizon, grass: grass, unit: unit)

                if let index = shown.firstIndex(where: { $0.friend.id == picked }) {
                    let item = shown[index], spot = Self.spots[index]
                    let width = (78 + 104 * spot.y) * unit
                    Bubble(name: item.friend.tag.name, words: words(item.friend, isHere: item.isHere))
                        .fixedSize()
                        .position(x: min(max(size.width * spot.x, 104), size.width - 104), y: horizon + grass * spot.y - width * 0.86)
                        .allowsHitTesting(false)
                        .transition(.scale(scale: 0.8, anchor: .bottom).combined(with: .opacity))
                }
            }
            .animation(.spring(duration: 0.45, bounce: 0.3), value: picked)
            .animation(.spring(duration: 0.6, bounce: 0.25), value: shown.map(\.friend.id))
        }
        .onChange(of: isWalking) { trot() }
    }

    private func words(_ friend: Friend, isHere: Bool) -> String {
        if let hello = friend.incoming?.hello { return "says \u{201C}\(hello.word)\u{201D}" }
        if isHere { return "is here" }
        return "is coming" + (friend.incoming?.starts.map { " around \($0.clock)" } ?? "")
    }

    private func myDog(size: CGSize, horizon: CGFloat, grass: CGFloat, unit: CGFloat) -> some View {
        // Close to you before a walk, out on the grass during one.
        let near = min(226 * unit, grass * 1.2, size.width * 0.6)
        let scale = isWalking ? 0.66 : 1
        let feet = isWalking ? CGPoint(x: size.width * 0.47, y: horizon + grass * 0.84) : CGPoint(x: min(near * 0.52, size.width * 0.34), y: horizon + grass + 3)
        return DogView(mine.look, mood: isWalking ? .happy : .open, gaze: CGPoint(x: 9, y: -3), trots: isTrotting,
                       ribbon: mine.space == .needsSpace)
            .frame(width: near)
            .scaleEffect(scale, anchor: .init(x: 0.5, y: 0.94))
            .position(x: feet.x, y: feet.y - near * 0.352)
            .allowsHitTesting(false)
            .animation(reduceMotion ? .easeOut(duration: 0.2) : .easeInOut(duration: 1.3), value: isWalking)
    }

    private func trot() {
        guard !reduceMotion else { return }
        isTrotting = true
        Task {
            try? await Task.sleep(for: .seconds(1.3))
            isTrotting = false
        }
    }
}

private struct Bubble: View {
    let name: String
    let words: String

    var body: some View {
        Text("\(Text(name).font(.wagSmall.weight(.heavy))) \(words)").font(.wagSmall)
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(Tone.pine, in: .capsule)
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }
}

/// Somebody always brings a ball.
private struct BouncingBall: View {
    let from: CGFloat
    let to: CGFloat
    let floor: CGFloat
    let unit: CGFloat
    @Environment(\.accessibilityReduceMotion) private var lessMotion
    @Environment(\.dogsHoldStill) private var holdStill
    private var reduceMotion: Bool { lessMotion || holdStill }

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            Canvas { canvas, _ in
                let t = reduceMotion ? 0.3 : context.date.timeIntervalSinceReferenceDate / 1.5
                let lap = t.truncatingRemainder(dividingBy: 2), along = lap < 1 ? lap : 2 - lap
                let hop = abs(sin(t * .pi * 2)) * 44 * unit, r = 8 * unit
                let at = CGPoint(x: from + (to - from) * along, y: floor - r - hop)
                let ball = Path(ellipseIn: CGRect(x: at.x - r, y: at.y - r, width: r * 2, height: r * 2))
                canvas.fill(Path(ellipseIn: CGRect(x: at.x - r * 0.8, y: floor - 2, width: r * 1.6, height: 4)), with: .color(Tone.pine.opacity(0.16)))
                canvas.fill(ball, with: .color(Tone.ball))
                var inside = canvas
                inside.clip(to: ball)
                inside.translateBy(x: at.x, y: at.y)
                inside.rotate(by: .radians(t * 5))
                for side in [-1.0, 1] {
                    inside.stroke(Path(ellipseIn: CGRect(x: side * r * 1.35 - r, y: -r, width: r * 2, height: r * 2)), with: .color(.white), lineWidth: r * 0.2)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

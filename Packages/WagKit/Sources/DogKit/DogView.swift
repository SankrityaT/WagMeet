import SwiftUI
import WagCore

/// A living dog. It stops drawing when it leaves the screen, and holds still, apart from
/// blinking, when the person has asked for less motion.
public struct DogView: View {
    public enum Pose: Sendable { case standing, portrait, peeking }
    public enum Facing: Sendable { case left, right }

    private let look: DogLook
    private let pose: Pose
    private let mood: DogMood
    private let facing: Facing
    private let gaze: CGPoint
    private let trots: Bool
    private let ribbon: Bool
    private let seed: Int
    private let shadow: Double
    private let frozen: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dogsHoldStill) private var holdStill
    @State private var epoch = Date()

    public init(_ look: DogLook, pose: Pose = .standing, mood: DogMood = .open, facing: Facing = .right,
                gaze: CGPoint? = nil, trots: Bool = false, ribbon: Bool = false, seed: Int = 0,
                shadow: Double = 0.16, frozen: Bool = false) {
        self.look = look
        self.pose = pose
        self.mood = mood
        self.facing = facing
        self.gaze = gaze ?? (pose == .standing ? CGPoint(x: 5, y: 0) : .zero)
        self.trots = trots
        self.ribbon = ribbon
        self.seed = seed
        self.shadow = shadow
        self.frozen = frozen
    }

    private var size: CGSize { pose == .standing ? DogArt.standingSize : DogArt.portraitSize }

    public var body: some View {
        Group {
            if frozen || holdStill {
                drawing(.still)
            } else {
                // 30 frames is plenty for a wag, and lets a dozen dogs share the screen. A trot gets all of them.
                TimelineView(.animation(minimumInterval: trots ? nil : 1 / 30)) { context in
                    drawing(.at(context.date.timeIntervalSince(epoch), seed: seed, joy: mood == .happy ? 1 : 0.55,
                                trotting: trots && !reduceMotion, calm: reduceMotion))
                }
            }
        }
        .aspectRatio(size.width / size.height, contentMode: .fit)
        .scaleEffect(x: facing == .left ? -1 : 1)
        .accessibilityHidden(true)
    }

    private func drawing(_ motion: DogMotion) -> some View {
        let art = DogArt(look: look, mood: mood, gaze: gaze, motion: motion, ribbon: ribbon)
        return Canvas { canvas, room in
            var c = canvas
            c.scaleBy(x: room.width / size.width, y: room.width / size.width)
            switch pose {
            case .standing: art.standing(c, shadow: shadow)
            case .portrait: art.portrait(c)
            case .peeking: art.portrait(c, showsCollar: false)
            }
        }
    }
}

public extension EnvironmentValues {
    /// Freezes every dog, for screenshots and shared pictures.
    @Entry var dogsHoldStill = false
}

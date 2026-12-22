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
    private let wearing: [Wear]
    private let seed: Int
    private let shadow: Double
    private let frozen: Bool

    /// Room above the drawing for a party hat. Drawn into, never laid out, so putting a hat on
    /// doesn't make the dog jump.
    private static let headroom: CGFloat = 48

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dogsHoldStill) private var holdStill
    @State private var epoch = Date()

    public init(_ look: DogLook, pose: Pose = .standing, mood: DogMood = .open, facing: Facing = .right,
                gaze: CGPoint? = nil, trots: Bool = false, ribbon: Bool = false, wearing: [Wear] = [], seed: Int = 0,
                shadow: Double = 0.16, frozen: Bool = false) {
        self.look = look
        self.pose = pose
        self.mood = mood
        self.facing = facing
        self.gaze = gaze ?? (pose == .standing ? CGPoint(x: 5, y: 0) : .zero)
        self.trots = trots
        self.ribbon = ribbon
        self.wearing = wearing
        self.seed = seed
        self.shadow = shadow
        self.frozen = frozen
    }

    /// A dog as its tag describes it: ribbon if it needs space, and whatever it has on.
    public init(_ tag: DogTag, pose: Pose = .standing, mood: DogMood = .open, facing: Facing = .right,
                gaze: CGPoint? = nil, trots: Bool = false, seed: Int = 0, shadow: Double = 0.16, frozen: Bool = false) {
        self.init(tag.look, pose: pose, mood: mood, facing: facing, gaze: gaze, trots: trots, ribbon: tag.space == .needsSpace,
                  wearing: tag.wearing, seed: seed, shadow: shadow, frozen: frozen)
    }

    private var size: CGSize { pose == .standing ? DogArt.standingSize : DogArt.portraitSize }

    /// Where a standing dog's mouth is, across and down its frame.
    public static func mouth(of look: DogLook, gaze: CGPoint = CGPoint(x: 5, y: 0)) -> UnitPoint { DogArt(look: look, gaze: gaze).mouth }

    public var body: some View {
        Color.clear
            .aspectRatio(size.width / size.height, contentMode: .fit)
            .overlay {
                GeometryReader { geo in
                    let above = Self.headroom * geo.size.width / size.width
                    drawing
                        .frame(width: geo.size.width, height: geo.size.height + above)
                        .offset(y: -above)
                }
            }
            .scaleEffect(x: facing == .left ? -1 : 1)
            .accessibilityHidden(true)
    }

    @ViewBuilder private var drawing: some View {
        if frozen || holdStill {
            canvas(.still)
        } else {
            // 30 frames is plenty for a wag, and lets a dozen dogs share the screen. A trot gets all of them.
            TimelineView(.animation(minimumInterval: trots ? nil : 1 / 30)) { context in
                canvas(.at(context.date.timeIntervalSince(epoch), seed: seed, joy: mood == .happy ? 1 : 0.55,
                           trotting: trots && !reduceMotion, calm: reduceMotion))
            }
        }
    }

    private func canvas(_ motion: DogMotion) -> some View {
        let art = DogArt(look: look, mood: mood, gaze: gaze, motion: motion, ribbon: ribbon, wearing: wearing)
        return Canvas { canvas, room in
            var c = canvas
            c.scaleBy(x: room.width / size.width, y: room.width / size.width)
            c.translateBy(x: 0, y: Self.headroom)
            switch pose {
            case .standing: art.standing(c, shadow: shadow)
            case .portrait: art.portrait(c)
            case .peeking: art.portrait(c, showsCollar: false)
            }
        }
        .allowsHitTesting(false)
    }
}

public extension EnvironmentValues {
    /// Freezes every dog, for screenshots and shared pictures.
    @Entry var dogsHoldStill = false
}

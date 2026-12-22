import DogKit
import SwiftUI

/// What the sky is doing. Follows the clock.
enum Sky: CaseIterable {
    case dawn, day, dusk, night

    init(_ date: Date, calendar: Calendar = .current) {
        self = switch calendar.component(.hour, from: date) {
        case 5..<8: .dawn
        case 8..<17: .day
        case 17..<20: .dusk
        default: .night
        }
    }

    struct Colours {
        let sky, sun, far, middle, near, path, leaf, leafShade, bigLeaf, bigLeafShade, cloud, text: Color
    }

    var colours: Colours {
        func c(_ hex: UInt32) -> Color { Color(RGB(hex)) }
        return switch self {
        case .dawn: Colours(sky: c(0xFFD9C4), sun: c(0xFFF0A8), far: c(0xB9DC94), middle: c(0x98CE79), near: c(0x79BD63), path: c(0xF3E2BC),
                            leaf: c(0x6DB463), leafShade: c(0x5AA156), bigLeaf: c(0x4A9553), bigLeafShade: c(0x3C8148), cloud: c(0xFFF4EC), text: Tone.onBright)
        case .day: Colours(sky: c(0xAEE1EE), sun: c(0xFFE27A), far: c(0xA5D884), middle: c(0x8ACB6C), near: c(0x72BC5B), path: c(0xEBDDB0),
                           leaf: c(0x5FAE57), leafShade: c(0x4E9A4D), bigLeaf: c(0x3F8C4C), bigLeafShade: c(0x347A43), cloud: .white, text: Tone.onBright)
        case .dusk: Colours(sky: c(0xF9B48F), sun: c(0xFF7F5C), far: c(0x9DBE78), middle: c(0x7BAA62), near: c(0x5F9654), path: c(0xE3C79A),
                            leaf: c(0x558F4F), leafShade: c(0x447B45), bigLeaf: c(0x386E43), bigLeafShade: c(0x2D5C39), cloud: c(0xFFD9C0), text: Tone.onBright)
        case .night: Colours(sky: c(0x17324A), sun: c(0xF6E7A9), far: c(0x1E4A45), middle: c(0x1B4038), near: c(0x16342D), path: c(0x2B5148),
                             leaf: c(0x245A4C), leafShade: c(0x1D4B40), bigLeaf: c(0x2A6350), bigLeafShade: c(0x215243), cloud: c(0x2A4A63), text: .white)
        }
    }
}

/// The park itself. The ground stretches to fill whatever room there is; trees keep their shape.
struct Scenery: View {
    let sky: Sky
    /// Where grass meets sky, in points from the top.
    let horizon: CGFloat
    /// How big a tree or cloud is here, against a 390 point phone.
    let unit: CGFloat

    @Environment(\.accessibilityReduceMotion) private var lessMotion
    @Environment(\.dogsHoldStill) private var holdStill
    private var reduceMotion: Bool { lessMotion || holdStill }

    private enum Shapes {
        // Drawn on a 390 by 322 piece of ground whose top edge is the horizon.
        static let far = Path(svg: "M0,6C60,-26 120,-16 176,0C240,18 300,-24 390,-6V322H0Z")
        static let middle = Path(svg: "M0,60C80,24 180,38 250,50C310,60 350,40 390,44V322H0Z")
        static let path = Path(svg: "M286,47C250,68 150,74 128,106C104,142 230,158 214,218C200,268 120,298 110,322H250C262,298 300,258 300,208C300,148 180,142 198,110C212,88 290,76 316,50Z")
        static let near = Path(svg: "M0,168C70,142 130,158 180,184C240,212 320,190 390,158V322H0Z")
        static let crown = Path(svg: "M0,-118C30,-118 48,-96 44,-72C58,-52 40,-26 0,-26C-40,-26 -58,-52 -44,-72C-48,-96 -30,-118 0,-118Z")
        static let crownShade = Path(svg: "M8,-112C32,-106 46,-92 42,-72C54,-54 40,-32 12,-28C34,-48 32,-86 8,-112Z")
        static let cloud = Path(svg: "M12,40C-4,40 -4,18 13,18C15,2 40,-4 50,10C66,0 86,10 84,24C98,24 98,40 84,40Z")
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 24, paused: reduceMotion)) { context in
            let t = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3600)
            Canvas { canvas, size in draw(canvas, size, t) }
        }
        .background(sky.colours.sky)
        .accessibilityHidden(true)
    }

    private func draw(_ canvas: GraphicsContext, _ size: CGSize, _ t: Double) {
        let c = sky.colours
        let across = size.width / 390, down = max(size.height - horizon, 1) / 322

        if sky == .night {
            for i in 0..<26 {
                let x = noise(i, 1) * size.width, y = noise(i, 2) * horizon * 0.86, r = 0.8 + noise(i, 3) * 1.1
                let glow = 0.55 + 0.45 * sin(t * (0.6 + noise(i, 4)) + Double(i))
                canvas.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(c.sun.opacity(glow)))
            }
        }
        let sun = 46 * unit * (sky == .night ? 0.8 : 1), sunY = horizon - (sky == .day ? 48 : sky == .night ? 74 : 14) * unit
        canvas.fill(Path(ellipseIn: CGRect(x: size.width * 0.8 - sun, y: sunY - sun, width: sun * 2, height: sun * 2)), with: .color(c.sun))
        for (x, y, scale, speed) in [(0.16, 86.0, 0.9, 0.11), (0.62, 116, 0.62, 0.07)] {
            var cloud = canvas
            cloud.translateBy(x: size.width * x - 45 * unit + 24 * unit * sin(t * speed + x * 9), y: horizon - y * unit)
            cloud.scaleBy(x: unit * scale, y: unit * scale)
            cloud.fill(Shapes.cloud, with: .color(c.cloud))
        }

        func ground(_ path: Path, _ colour: Color) {
            canvas.fill(path.applying(CGAffineTransform(a: across, b: 0, c: 0, d: down, tx: 0, ty: horizon)), with: .color(colour))
        }
        func tree(_ x: Double, _ y: Double, _ scale: Double, _ leaf: Color, _ shade: Color, _ phase: Double) {
            var tree = canvas
            tree.translateBy(x: x * across, y: horizon + y * down)
            tree.scaleBy(x: scale * unit, y: scale * unit)
            tree.rotate(by: .degrees(1.3 * sin(t * 1.25 + phase)))
            tree.fill(Path(roundedRect: CGRect(x: -5, y: -34, width: 10, height: 38), cornerRadius: 4), with: .color(Color(RGB(sky == .night ? 0x4B3A2B : 0x7B5A3C))))
            tree.fill(Shapes.crown, with: .color(leaf))
            tree.fill(Shapes.crownShade, with: .color(shade))
        }

        ground(Shapes.far, c.far)
        tree(34, 14, 0.62, c.leaf, c.leafShade, 0)
        tree(70, 10, 0.46, c.leaf, c.leafShade, 1)
        tree(240, 18, 0.5, c.leaf, c.leafShade, 2)
        tree(362, 12, 0.74, c.leaf, c.leafShade, 3)
        ground(Shapes.middle, c.middle)
        ground(Shapes.path, c.path)
        ground(Shapes.near, c.near.opacity(0.62))
        tree(3, 132, 0.98, c.bigLeaf, c.bigLeafShade, 4)
    }

    private func noise(_ i: Int, _ salt: Int) -> Double {
        let x = sin(Double(i * 127 + salt * 311)) * 43758.5453
        return x - x.rounded(.down)
    }
}

import DogKit
import SwiftUI

/// What the sky is doing. Follows the clock.
nonisolated enum Sky: CaseIterable {
    case dawn, day, dusk, night

    init(_ date: Date, calendar: Calendar = .current) {
        self = switch calendar.component(.hour, from: date) {
        case 5..<8: .dawn
        case 8..<17: .day
        case 17..<20: .dusk
        default: .night
        }
    }
}

/// Every colour in the park, for one kind of light in one season.
struct ParkColours {
    var sky, sun, far, middle, near, path, leaf, leafShade, bigLeaf, bigLeafShade, cloud, trunk: RGB
    let snow: RGB?

    init(_ light: Sky, _ season: Season) {
        func c(_ hex: UInt32) -> RGB { RGB(hex) }
        switch light {
        case .dawn: (sky, sun, far, middle, near, path) = (c(0xFFD9C4), c(0xFFF0A8), c(0xB9DC94), c(0x98CE79), c(0x79BD63), c(0xF3E2BC))
            (leaf, leafShade, bigLeaf, bigLeafShade, cloud, trunk) = (c(0x6DB463), c(0x5AA156), c(0x4A9553), c(0x3C8148), c(0xFFF4EC), c(0x7B5A3C))
        case .day: (sky, sun, far, middle, near, path) = (c(0xAEE1EE), c(0xFFE27A), c(0xA5D884), c(0x8ACB6C), c(0x72BC5B), c(0xEBDDB0))
            (leaf, leafShade, bigLeaf, bigLeafShade, cloud, trunk) = (c(0x5FAE57), c(0x4E9A4D), c(0x3F8C4C), c(0x347A43), c(0xFFFFFF), c(0x7B5A3C))
        case .dusk: (sky, sun, far, middle, near, path) = (c(0xF9B48F), c(0xFF7F5C), c(0x9DBE78), c(0x7BAA62), c(0x5F9654), c(0xE3C79A))
            (leaf, leafShade, bigLeaf, bigLeafShade, cloud, trunk) = (c(0x558F4F), c(0x447B45), c(0x386E43), c(0x2D5C39), c(0xFFD9C0), c(0x6B4B32))
        case .night: (sky, sun, far, middle, near, path) = (c(0x17324A), c(0xF6E7A9), c(0x1E4A45), c(0x1B4038), c(0x16342D), c(0x2B5148))
            (leaf, leafShade, bigLeaf, bigLeafShade, cloud, trunk) = (c(0x245A4C), c(0x1D4B40), c(0x2A6350), c(0x215243), c(0x2A4A63), c(0x4B3A2B))
        }
        let isNight = light == .night
        switch season {
        case .spring, .summer: snow = nil
        case .autumn:
            snow = nil
            func turn(_ colour: RGB, _ hex: UInt32) -> RGB { colour.mixed(with: isNight ? c(hex).mixed(with: c(0x17324A), 0.6) : c(hex), 0.9) }
            leaf = turn(leaf, 0xEC9A45); leafShade = turn(leafShade, 0xD67F2E)
            bigLeaf = turn(bigLeaf, 0xD9603A); bigLeafShade = turn(bigLeafShade, 0xBF4A29)
            let dry = isNight ? c(0x3F4A35) : c(0xDCBF62)
            far = far.mixed(with: dry, 0.5); middle = middle.mixed(with: dry, 0.4); near = near.mixed(with: dry, 0.26)
        case .winter:
            let bright: RGB, shade: RGB
            switch light {
            case .day: bright = c(0xF2F8FB); shade = c(0xCFE0EA); snow = c(0xFFFFFF)
            case .dawn, .dusk: bright = c(0xFBE6DA); shade = c(0xE7C6B8); snow = c(0xFFF0E6)
            case .night: bright = c(0x58788C); shade = c(0x3C5A6E); snow = c(0x7C9BAC)
            }
            sky = sky.mixed(with: isNight ? c(0x22405A) : c(0xD5E4EC), light == .day || isNight ? 0.5 : 0.2)
            far = far.mixed(with: bright.mixed(with: shade, 0.45), 0.86)
            middle = middle.mixed(with: bright.mixed(with: shade, 0.2), 0.92)
            near = near.mixed(with: bright.mixed(with: shade, 0.62), 0.9)
            path = path.mixed(with: bright.mixed(with: shade, 0.05), 0.8)
            func frost(_ colour: RGB, _ hex: UInt32) -> RGB { colour.mixed(with: isNight ? c(0x2C5A5A) : c(hex), 0.75) }
            leaf = frost(leaf, 0x5E958A); leafShade = frost(leafShade, 0x4C8277)
            bigLeaf = frost(bigLeaf, 0x467C74); bigLeafShade = frost(bigLeafShade, 0x386A63)
        }
    }
}

/// The park itself. The ground stretches to fill whatever room there is; trees keep their shape.
struct Scenery: View {
    let sky: Sky
    let season: Season
    /// Where grass meets sky, in points from the top.
    let horizon: CGFloat
    /// How big a tree or cloud is here, against a 390 point phone.
    let unit: CGFloat
    /// A widget is a still picture.
    var isStill = false

    @Environment(\.accessibilityReduceMotion) private var lessMotion
    @Environment(\.dogsHoldStill) private var holdStill
    private var holds: Bool { lessMotion || holdStill || isStill }

    private enum Shapes {
        // Drawn on a 390 by 322 piece of ground whose top edge is the horizon.
        static let far = Path(svg: "M0,6C60,-26 120,-16 176,0C240,18 300,-24 390,-6V322H0Z")
        static let middle = Path(svg: "M0,60C80,24 180,38 250,50C310,60 350,40 390,44V322H0Z")
        static let path = Path(svg: "M286,47C250,68 150,74 128,106C104,142 230,158 214,218C200,268 120,298 110,322H250C262,298 300,258 300,208C300,148 180,142 198,110C212,88 290,76 316,50Z")
        static let near = Path(svg: "M0,168C70,142 130,158 180,184C240,212 320,190 390,158V322H0Z")
        static let crown = Path(svg: "M0,-118C30,-118 48,-96 44,-72C58,-52 40,-26 0,-26C-40,-26 -58,-52 -44,-72C-48,-96 -30,-118 0,-118Z")
        static let crownShade = Path(svg: "M8,-112C32,-106 46,-92 42,-72C54,-54 40,-32 12,-28C34,-48 32,-86 8,-112Z")
        static let snow = Path(svg: "M0,-121C32,-121 50,-98 46,-74C40,-80 33,-74 28,-82C22,-90 14,-80 6,-88C-2,-96 -10,-84 -18,-88C-28,-92 -34,-78 -45,-73C-50,-97 -32,-121 0,-121Z")
        static let cloud = Path(svg: "M12,40C-4,40 -4,18 13,18C15,2 40,-4 50,10C66,0 86,10 84,24C98,24 98,40 84,40Z")
        static let leaf = Path(svg: "M0,-4C5,-3 5,3 0,5C-5,3 -5,-3 0,-4Z")
    }

    var body: some View {
        let colours = ParkColours(sky, season)
        TimelineView(.animation(minimumInterval: 1 / 24, paused: holds)) { context in
            let t = holds ? 0 : context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3600)
            Canvas { canvas, size in draw(canvas, size, t, colours) }
        }
        .background(Color(colours.sky))
        .accessibilityHidden(true)
    }

    private func dot(_ x: Double, _ y: Double, _ r: Double) -> Path { Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)) }

    private func draw(_ canvas: GraphicsContext, _ size: CGSize, _ t: Double, _ c: ParkColours) {
        let width = Double(size.width), height = Double(size.height), line = Double(horizon), u = Double(unit)
        let across = width / 390, down = max(height - line, 1) / 322

        if sky == .night {
            for i in 0..<26 {
                let glow = 0.55 + 0.45 * sin(t * (0.6 + noise(i, 4)) + Double(i))
                canvas.fill(dot(noise(i, 1) * width, noise(i, 2) * line * 0.86, 0.8 + noise(i, 3) * 1.1), with: .color(Color(c.sun).opacity(glow)))
            }
        }
        let sunSize = 46 * u * (sky == .night ? 0.76 : 1)
        let sunHeight: Double = switch sky {
        case .day: 40
        case .night: 60
        case .dawn, .dusk: 12
        }
        canvas.fill(dot(width * 0.8, line - sunHeight * u, sunSize), with: .color(Color(c.sun)))
        for (x, y, scale, speed) in [(0.16, 92.0, 0.9, 0.11), (0.6, 112.0, 0.6, 0.07)] {
            var cloud = canvas
            cloud.translateBy(x: width * x - 45 * u + 24 * u * sin(t * speed + x * 9), y: line - y * u)
            cloud.scaleBy(x: u * scale, y: u * scale)
            cloud.fill(Shapes.cloud, with: .color(Color(c.cloud)))
        }

        func ground(_ path: Path, _ colour: Color) {
            canvas.fill(path.applying(CGAffineTransform(a: across, b: 0, c: 0, d: down, tx: 0, ty: line)), with: .color(colour))
        }
        func tree(_ x: Double, _ y: Double, _ scale: Double, _ leaf: RGB, _ shade: RGB, _ phase: Double) {
            var tree = canvas
            tree.translateBy(x: x * across, y: line + y * down)
            tree.scaleBy(x: scale * u, y: scale * u)
            tree.rotate(by: .degrees(1.3 * sin(t * 1.25 + phase)))
            tree.fill(Path(roundedRect: CGRect(x: -5, y: -34, width: 10, height: 38), cornerRadius: 4), with: .color(Color(c.trunk)))
            tree.fill(Shapes.crown, with: .color(Color(leaf)))
            tree.fill(Shapes.crownShade, with: .color(Color(shade)))
            if let snow = c.snow { tree.fill(Shapes.snow, with: .color(Color(snow))) }
            if season == .spring {
                for (x, y, r) in [(-26.0, -88.0, 5.0), (-8, -102, 4), (14, -92, 5.5), (28, -70, 5), (-30, -58, 4.5), (-6, -70, 5), (10, -48, 4.5), (-14, -42, 3.5)] {
                    tree.fill(dot(x, y, r), with: .color(Color(sky == .night ? RGB(0x8C6F8F) : RGB(0xFFD0DF))))
                }
            }
        }

        ground(Shapes.far, Color(c.far))
        tree(34, 14, 0.62, c.leaf, c.leafShade, 0)
        tree(70, 10, 0.46, c.leaf, c.leafShade, 1)
        tree(240, 18, 0.5, c.leaf, c.leafShade, 2)
        tree(362, 12, 0.74, c.leaf, c.leafShade, 3)
        ground(Shapes.middle, Color(c.middle))
        ground(Shapes.path, Color(c.path))
        ground(Shapes.near, Color(c.near).opacity(0.62))
        tree(3, 132, 0.98, c.bigLeaf, c.bigLeafShade, 4)
        weather(canvas, width, height, line, u, t)
    }

    /// Snow, leaves or flowers. A little goes a long way.
    private func weather(_ canvas: GraphicsContext, _ width: Double, _ height: Double, _ line: Double, _ u: Double, _ t: Double) {
        /// Falls from top to bottom and comes round again.
        func fall(_ i: Int, _ speed: Double) -> Double { (noise(i, 2) * (height + 20) + t * speed * (0.7 + noise(i, 3) * 0.6)).truncatingRemainder(dividingBy: height + 20) - 10 }
        switch season {
        case .summer: break
        case .spring:
            for i in 0..<14 {
                let colour = [RGB(0xFFFFFF), RGB(0xFFD0DF), RGB(0xF7E08A)][i % 3]
                canvas.fill(dot(noise(i, 5) * width, line + (height - line) * (0.4 + noise(i, 6) * 0.56), 2.4 * u), with: .color(Color(colour).opacity(sky == .night ? 0.5 : 1)))
            }
        case .autumn:
            for i in 0..<11 {
                var leaf = canvas
                leaf.translateBy(x: noise(i, 1) * width + 16 * sin(t * 0.7 + Double(i)), y: fall(i, 22))
                leaf.rotate(by: .degrees(t * 40 + Double(i) * 50))
                leaf.scaleBy(x: u, y: u)
                leaf.fill(Shapes.leaf, with: .color(Color([RGB(0xEC9A45), RGB(0xD9603A), RGB(0xF0BE55)][i % 3])))
            }
        case .winter:
            for i in 0..<28 {
                canvas.fill(dot(noise(i, 1) * width + 9 * sin(t * 0.5 + Double(i)), fall(i, 18), (1.4 + noise(i, 4) * 1.5) * u), with: .color(.white.opacity(0.9)))
            }
        }
    }

    private func noise(_ i: Int, _ salt: Int) -> Double {
        let x = sin(Double(i * 127 + salt * 311)) * 43758.5453
        return x - x.rounded(.down)
    }
}

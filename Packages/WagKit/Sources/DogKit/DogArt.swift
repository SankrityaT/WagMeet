import SwiftUI
import WagCore

/// How a dog feels right now.
public enum DogMood: Sendable { case open, happy }

/// The drawing itself. Everything is a shape, so a dog is sharp at any size and weighs nothing.
struct DogArt {
    let look: DogLook
    var mood = DogMood.open
    var gaze = CGPoint.zero
    var motion = DogMotion.still
    var ribbon = false
    var wearing: [Wear] = []

    static let ink = RGB(0x14281F)

    private var coat: Color { Color(look.coat) }
    private var light: Color { Color(look.light) }
    private func shade(_ amount: Double) -> Color { Color(look.coat.mixed(with: Self.ink, amount)) }
    private var ink: Color { Color(Self.ink) }
    private var isFluffy: Bool { look.fur == .fluffy }

    // MARK: Paths

    private enum Shapes {
        static let head = Path(svg: "M-50,-6C-50,-42 -27,-50 0,-50C27,-50 50,-42 50,-6C50,8 57,14 52,28C46,43 22,48 0,48C-22,48 -46,43 -52,28C-57,14 -50,8 -50,-6Z")
        static let fluff = Path(svg: "M-48,-10C-46,-44 -24,-52 0,-52C24,-52 46,-44 48,-10C58,-6 55,4 60,10C66,16 58,24 61,31C56,38 48,38 42,46C34,46 28,54 18,51C10,57 -10,57 -18,51C-28,54 -34,46 -42,46C-48,38 -56,38 -61,31C-58,24 -66,16 -60,10C-55,4 -58,-6 -48,-10Z")
        static let pointy = (Path(svg: "M18,-40C22,-62 32,-82 40,-84C48,-84 55,-46 47,-14Z"), Path(svg: "M30,-42C32,-58 37,-70 41,-71C46,-68 48,-48 46,-32Z"))
        static let big = (Path(svg: "M10,-40C16,-68 34,-96 46,-95C58,-92 62,-48 47,-12Z"), Path(svg: "M25,-44C30,-64 39,-81 45,-81C51,-76 53,-52 46,-32Z"))
        static let tufted = (Path(svg: "M18,-42C22,-58 32,-72 41,-71C51,-69 56,-42 50,-20Z"), Path(svg: "M30,-44C33,-54 38,-61 42,-60C47,-56 48,-44 45,-34Z"))
        static let floppy = Path(svg: "M30,-42C48,-50 64,-34 67,-8C69,14 62,28 54,28C44,28 42,6 40,-10C38,-24 26,-32 30,-42Z")
        static let long = Path(svg: "M32,-36C52,-42 68,-20 71,10C73,38 66,54 56,54C44,54 41,26 41,4C41,-12 28,-24 32,-36Z")
        static let folded = Path(svg: "M22,-46C36,-54 54,-44 56,-22C56,-10 48,-8 43,-14C36,-24 22,-32 22,-46Z")
        static let mask = Path(svg: "M0,-22C-8,-34 -30,-32 -38,-14C-46,2 -58,6 -58,30L-40,60L40,60L58,30C58,6 46,2 38,-14C30,-32 8,-34 0,-22Z")
        static let blaze = Path(svg: "M-7,-60C-6,-34 -9,-14 -22,0C-40,10 -44,34 -30,60L30,60C44,34 40,10 22,0C9,-14 6,-34 7,-60Z")
        static let cream = Path(svg: "M-66,18C-50,0 -34,8 -24,8C-14,4 14,4 24,8C34,8 50,0 66,18L50,64L-50,64Z")
        static let nose = Path(svg: "M-10.5,9Q0,4 10.5,9Q10,19 0,20.5Q-10,19 -10.5,9Z")
        static let mouth = Path(svg: "M0,18V26M-13,25Q-7,33 0,26.5Q7,33 13,25")
        static let laugh = Path(svg: "M-11,27Q0,32 11,27Q10,44 0,44Q-10,44 -11,27Z")
        static let tongue = Path(svg: "M-6.5,33Q0,30 6.5,33L6,45Q0,52 -6,45Z")
    }

    private var headShape: Path { isFluffy ? Shapes.fluff : Shapes.head }

    /// Turns a copy of the canvas around a point.
    private func turned(_ canvas: GraphicsContext, _ degrees: Double, around p: CGPoint) -> GraphicsContext {
        guard degrees != 0 else { return canvas }
        var copy = canvas
        copy.translateBy(x: p.x, y: p.y)
        copy.rotate(by: .degrees(degrees))
        copy.translateBy(x: -p.x, y: -p.y)
        return copy
    }

    private func dot(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double? = nil) -> Path {
        Path(ellipseIn: CGRect(x: x - rx, y: y - (ry ?? rx), width: rx * 2, height: (ry ?? rx) * 2))
    }

    private func bothSides(_ canvas: GraphicsContext, _ draw: (GraphicsContext) -> Void) {
        draw(canvas)
        var mirrored = canvas
        mirrored.scaleBy(x: -1, y: 1)
        draw(mirrored)
    }

    // MARK: Head

    /// Drawn around its own centre, about 104 wide.
    func head(_ canvas: GraphicsContext) {
        let standing: (outer: Path, inner: Path)? = switch look.ears {
        case .pointy: Shapes.pointy
        case .big: Shapes.big
        case .tufted: Shapes.tufted
        default: nil
        }
        if let standing {
            let pink = Color(look.marking == .mask ? RGB(0xE9D9D2) : RGB(0xEFA79B))
            bothSides(canvas) { side in
                let ear = turned(side, motion.ear, around: CGPoint(x: 34, y: -20))
                ear.fill(standing.outer, with: .color(isFluffy ? coat : shade(0.12)))
                ear.fill(standing.inner, with: .color(pink))
            }
        }

        canvas.fill(headShape, with: .color(coat))
        var inside = canvas
        inside.clip(to: headShape)
        markings(inside)

        if standing == nil { hangingEars(canvas) }
        face(canvas)

        guard !wearing.isEmpty else { return }
        var worn = canvas
        worn.translateBy(x: gaze.x * 0.9, y: gaze.y)
        dress(worn, .eyes)
        // A poodle's hat sits on top of the hair.
        if look.ears == .curly { worn.translateBy(x: 0, y: -20) }
        dress(worn, .head)
    }

    private func dress(_ canvas: GraphicsContext, _ slot: Wear.Slot) {
        for item in wearing where item.slot == slot { WearArt.all[item]?.draw(canvas) }
    }

    private func markings(_ canvas: GraphicsContext) {
        let dx = gaze.x, dy = gaze.y
        var shifted = canvas
        shifted.translateBy(x: dx * (look.marking == .mask ? 0.5 : 1), y: 0)
        switch look.marking {
        case .mask: shifted.fill(Shapes.mask, with: .color(light))
        case .blaze: shifted.fill(Shapes.blaze, with: .color(light))
        case .cream:
            canvas.fill(Shapes.cream, with: .color(light))
            for x in [-20.0, 20] { canvas.fill(dot(x + dx, -22 + dy, 8, 5), with: .color(light)) }
        case .tan:
            for x in [-19.0, 19] { canvas.fill(dot(x + dx, -21 + dy, 6.5, 5), with: .color(light)) }
        case .spots:
            for (x, y, r) in [(-26.0, -34.0, 7.0), (8, -42, 5), (34, -22, 6), (-42, 14, 5), (42, 22, 6), (-10, -26, 3.6)] {
                canvas.fill(dot(x, y, r), with: .color(spot))
            }
        case .plain, .muzzle, .dusky: break
        }
        let muzzle: Color? = switch look.marking {
        case .plain: isFluffy ? .white : Color(look.coat.mixed(with: RGB(0xFFFFFF), 0.22))
        case .spots: .white
        case .muzzle, .tan: light
        case .dusky: Color(RGB(0x3A2C28))
        case .mask, .blaze, .cream: nil
        }
        if let muzzle {
            let wide = look.marking == .dusky
            canvas.fill(dot(dx * 1.3, 24 + dy, wide ? 31 : 27, wide ? 24 : 20), with: .color(muzzle))
        }
    }

    /// Dark on a pale dog, darker on a dark one.
    private var spot: Color { Color(look.coat.mixed(with: RGB(0x222423), 0.88)) }

    private func hangingEars(_ canvas: GraphicsContext) {
        let colour: Color = switch (look.ears, look.marking) {
        case (_, .spots): spot
        case (.folded, .dusky): Color(RGB(0x3A2C28))
        default: shade(0.2)
        }
        if look.ears == .curly {
            let top = Color(look.coat.mixed(with: look.light, 0.45))
            canvas.fill(dot(-24, -46, 20), with: .color(top))
            canvas.fill(dot(24, -46, 20), with: .color(top))
            canvas.fill(dot(0, -56, 24), with: .color(top))
        }
        bothSides(canvas) { side in
            let ear = turned(side, motion.flap, around: CGPoint(x: 34, y: -38))
            switch look.ears {
            case .floppy: ear.fill(Shapes.floppy, with: .color(colour))
            case .long: ear.fill(Shapes.long, with: .color(colour))
            case .folded: ear.fill(Shapes.folded, with: .color(colour))
            case .curly:
                ear.fill(dot(54, -8, 19), with: .color(colour))
                ear.fill(dot(60, 14, 20), with: .color(colour))
                ear.fill(dot(54, 34, 15), with: .color(colour))
            case .pointy, .big, .tufted: break
            }
        }
    }

    private func face(_ canvas: GraphicsContext) {
        let dusky = look.marking == .dusky
        // Ink eyes vanish on a very dark coat, so a dark dog gets a rim of light.
        let isDark = look.coat.red * 0.3 + look.coat.green * 0.59 + look.coat.blue * 0.11 < 0.36
        let onLight = look.marking == .mask || look.marking == .blaze
        let rim = isDark && !onLight
        let spread = dusky ? 25.0 : 22

        for side in [-1.0, 1] {
            let x = side * spread + gaze.x * 1.2, y = -3 + gaze.y
            if mood == .happy {
                var arc = Path()
                arc.move(to: CGPoint(x: x - 8, y: y + 3))
                arc.addQuadCurve(to: CGPoint(x: x + 8, y: y + 3), control: CGPoint(x: x, y: y - 8))
                canvas.stroke(arc, with: .color(rim ? Color(RGB(0xF4EDE4)) : ink), style: StrokeStyle(lineWidth: 4.4, lineCap: .round))
                continue
            }
            var eye = canvas
            eye.translateBy(x: x, y: y)
            eye.scaleBy(x: 1, y: max(motion.eyes, 0.08))
            if rim { eye.fill(dot(0, 0, 8.4, 9.6), with: .color(Color(RGB(0xF4EDE4)))) }
            eye.fill(dot(0, 0, 6.8, 8.4), with: .color(ink))
            if look.blueEyes {
                eye.fill(dot(0.4, 0.4, 5, 6.4), with: .color(Color(RGB(0x2F7FC4))))
                eye.fill(dot(0.6, 0.4, 2.7, 4), with: .color(ink))
            }
            eye.fill(dot(2.2, -3.4, 2.3), with: .color(.white))
        }

        var muzzle = canvas
        muzzle.translateBy(x: gaze.x * 1.45, y: gaze.y)
        if mood == .happy {
            muzzle.fill(Shapes.laugh, with: .color(Color(RGB(0x7A2B2C))))
            var lick = muzzle
            lick.translateBy(x: 0, y: 32)
            lick.scaleBy(x: 1, y: motion.tongue)
            lick.translateBy(x: 0, y: -32)
            lick.fill(Shapes.tongue, with: .color(Color(RGB(0xF0788A))))
        }
        muzzle.stroke(Shapes.mouth, with: .color(dusky ? Color(RGB(0xF1DCD0)) : ink),
                      style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
        muzzle.fill(Shapes.nose, with: .color(dusky ? Color(RGB(0x120F0E)) : ink))
        muzzle.fill(dot(-3.5, 10.2, 3.2, 1.7), with: .color(.white.opacity(0.55)))
    }

    private func collar(_ canvas: GraphicsContext, _ band: Path, bell: CGPoint, size: Double) {
        canvas.fill(band, with: .color(Color(look.collar)))
        canvas.fill(dot(bell.x, bell.y, size), with: .color(Color(RGB(0xF3CF45))))
        canvas.fill(dot(bell.x, bell.y, size * 0.36), with: .color(Color(RGB(0xC99A1C))))
        guard ribbon else { return }
        // A yellow ribbon on a lead or collar is how people already say "give this dog room".
        let yellow = Color(RGB(0xFFD21F)), edge = Color(RGB(0x8A6A00))
        let at = CGPoint(x: bell.x + 26, y: bell.y - 16)
        for (dx, dy) in [(-11.0, -5.0), (11, -5)] {
            let loop = dot(at.x + dx, at.y + dy, 11, 7.5)
            canvas.fill(loop, with: .color(yellow)); canvas.stroke(loop, with: .color(edge), lineWidth: 2)
        }
        for dx in [-8.0, 8] {
            var tail = Path(); tail.move(to: at); tail.addLine(to: CGPoint(x: at.x + dx, y: at.y + 20))
            canvas.stroke(tail, with: .color(edge), style: StrokeStyle(lineWidth: 9, lineCap: .round))
            canvas.stroke(tail, with: .color(yellow), style: StrokeStyle(lineWidth: 5.5, lineCap: .round))
        }
        canvas.fill(dot(at.x, at.y, 5.5), with: .color(yellow)); canvas.stroke(dot(at.x, at.y, 5.5), with: .color(edge), lineWidth: 2)
    }

    // MARK: Head and shoulders, facing you

    static let portraitSize = CGSize(width: 180, height: 234)

    func portrait(_ canvas: GraphicsContext, showsCollar: Bool = true) {
        var c = canvas
        c.translateBy(x: 90, y: 104)
        c.fill(isFluffy ? Path(svg: "M-76,130C-80,96 -62,54 0,46C62,54 80,96 76,130Z") : Path(svg: "M-62,130C-62,72 -40,44 0,44C40,44 62,72 62,130Z"), with: .color(coat))
        if [.mask, .blaze, .cream, .tan].contains(look.marking) {
            c.fill(Path(svg: "M-30,130C-32,86 -20,54 0,54C20,54 32,86 30,130Z"), with: .color(light))
        }
        if look.marking == .spots {
            for (x, y, r) in [(-40.0, 92.0, 7.0), (38, 82, 6), (-8, 112, 6), (22, 116, 5)] { c.fill(dot(x, y, r), with: .color(spot)) }
        }
        c.fill(Path(CGRect(x: -40, y: 26, width: 80, height: 34)), with: .color(coat))
        if showsCollar {
            collar(c, Path(svg: "M-43,40Q0,72 43,40L46,55Q0,88 -46,55Z"), bell: CGPoint(x: 0, y: 76), size: 10)
            dress(c, .neck)
        }
        var h = c
        h.translateBy(x: 0, y: motion.bob)
        head(turned(h, motion.tilt, around: CGPoint(x: 0, y: 40)))
    }

    // MARK: The whole dog, side on

    static let standingSize = CGSize(width: 290, height: 232)
    static let ground = 210.0

    private var frame: (length: Double, legs: Double, depth: Double, head: Double) {
        switch look.build {
        case .low: (126, 20, 58, 1.0)
        case .compact: (92, 30, 60, 1.06)
        case .medium: (102, 42, isFluffy ? 72 : 56, isFluffy ? 1.1 : 1.0)
        case .tall: (112, 54, isFluffy ? 72 : 60, 1.0)
        }
    }

    func standing(_ canvas: GraphicsContext, shadow: Double = 0.16) {
        var c = canvas
        c.translateBy(x: 0, y: 8)
        let f = frame, g = Self.ground
        let x0 = 52.0, x1 = x0 + f.length, bottom = g - f.legs, top = bottom - f.depth
        c.fill(dot((x0 + x1) / 2 + 6, g + 1, f.length / 2 + 34, 9), with: .color(ink.opacity(shadow)))
        c.translateBy(x: 0, y: motion.lift)

        let paleLegs = [.mask, .blaze, .cream].contains(look.marking)
        let paw = paleLegs || look.marking == .tan ? look.light : look.coat
        let legWidth = isFluffy ? 25.0 : 21
        func leg(_ x: Double, _ colour: Color, _ foot: Color, _ swing: Double) {
            let l = turned(c, swing, around: CGPoint(x: x + legWidth / 2, y: bottom - 8))
            l.fill(Path(roundedRect: CGRect(x: x, y: g - f.legs - 20, width: legWidth, height: f.legs + 20), cornerRadius: legWidth / 2), with: .color(colour))
            l.fill(Path(roundedRect: CGRect(x: x - 1, y: g - 13, width: legWidth + 7, height: 13), cornerRadius: 6.5), with: .color(foot))
        }
        let farPaw = Color(paw.mixed(with: Self.ink, 0.2))
        leg(x0 + 18, shade(0.26), farPaw, -motion.stride)
        leg(x1 - 20, shade(0.26), farPaw, motion.stride)
        tail(turned(c, motion.tail, around: CGPoint(x: x0 + 8, y: top + 10)), x0, top)

        var body = c
        body.translateBy(x: 0, y: bottom)
        body.scaleBy(x: 1, y: 1 + motion.breath)
        body.translateBy(x: 0, y: -bottom)
        torso(body, x0: x0, x1: x1, top: top, bottom: bottom, depth: f.depth, legs: f.legs)

        leg(x0 + 2, coat, Color(paw), motion.stride)
        leg(x1 - 4, paleLegs ? light : coat, Color(paw), -motion.stride)

        var h = c
        h.translateBy(x: x1 + 2, y: top - 14 * f.head - 4 + motion.bob)
        h = turned(h, motion.tilt, around: CGPoint(x: 0, y: 40))
        h.scaleBy(x: f.head, y: f.head)
        collar(h, Path(svg: "M-38,34Q2,66 42,30L44,44Q4,78 -40,48Z"), bell: CGPoint(x: 8, y: 64), size: 8.5)
        var neck = h
        neck.translateBy(x: 6, y: -4)
        neck.scaleBy(x: 0.86, y: 0.86)
        dress(neck, .neck)
        head(h)
    }

    /// Where the mouth is when standing, so there can be something in it.
    var mouth: UnitPoint {
        let f = frame, top = Self.ground - f.legs - f.depth
        let across = 54 + f.length + (Double(gaze.x) * 1.45 + 6) * f.head, down = 4 + top + 16 * f.head
        return UnitPoint(x: across / Double(Self.standingSize.width), y: down / Double(Self.standingSize.height))
    }

    private func torso(_ c: GraphicsContext, x0: Double, x1: Double, top: Double, bottom: Double, depth: Double, legs: Double) {
        if isFluffy {
            let l = x1 - x0
            for (a, b, r) in [(0.0, 0.3, 20.0), (0, 0.7, 18), (0.25, 0.02, 18), (0.55, -0.02, 18), (0.3, 0.98, 15), (0.6, 1, 14)] {
                c.fill(dot(x0 + a * l, top + b * depth, r), with: .color(coat))
            }
        }
        var body = Path()
        body.move(to: CGPoint(x: x0 - 6, y: top + depth * 0.55))
        body.addCurve(to: CGPoint(x: x0 + 38, y: top), control1: CGPoint(x: x0 - 6, y: top + 2), control2: CGPoint(x: x0 + 18, y: top - 2))
        body.addLine(to: CGPoint(x: x1 - 22, y: top - 4))
        body.addCurve(to: CGPoint(x: x1 + 16, y: top + depth * 0.62), control1: CGPoint(x: x1 + 16, y: top - 8), control2: CGPoint(x: x1 + 22, y: top + 20))
        body.addCurve(to: CGPoint(x: x1 - 40, y: bottom), control1: CGPoint(x: x1 + 10, y: bottom + 6), control2: CGPoint(x: x1 - 24, y: bottom + 4))
        body.addLine(to: CGPoint(x: x0 + 30, y: legs > 30 ? bottom - 4 : bottom))
        body.addCurve(to: CGPoint(x: x0 - 6, y: top + depth * 0.55), control1: CGPoint(x: x0 + 6, y: bottom + 4), control2: CGPoint(x: x0 - 6, y: bottom - 8))
        body.closeSubpath()
        c.fill(body, with: .color(coat))

        var inside = c
        inside.clip(to: body)
        switch look.marking {
        case .mask, .blaze, .cream, .tan:
            var chest = Path()
            chest.move(to: CGPoint(x: x1 - 26, y: top - 14))
            chest.addCurve(to: CGPoint(x: x0 + 34, y: bottom - 9), control1: CGPoint(x: x1 - 30, y: top + depth * 0.5), control2: CGPoint(x: x1 - 20, y: bottom - 14))
            for p in [(x0 + 30, bottom + 20), (x1 + 40, bottom + 20), (x1 + 40, top - 20)] { chest.addLine(to: CGPoint(x: p.0, y: p.1)) }
            inside.fill(chest, with: .color(light))
        case .muzzle:
            var chest = Path()
            chest.move(to: CGPoint(x: x1 - 10, y: top))
            chest.addCurve(to: CGPoint(x: x1 - 30, y: bottom + 4), control1: CGPoint(x: x1 - 14, y: top + depth * 0.5), control2: CGPoint(x: x1 - 10, y: bottom - 8))
            chest.addLine(to: CGPoint(x: x1 + 40, y: bottom + 4)); chest.addLine(to: CGPoint(x: x1 + 40, y: top))
            inside.fill(chest, with: .color(light))
        case .spots:
            for (a, b, r) in [(0.06, 0.4, 7.0), (0.2, 0.2, 5), (0.3, 0.6, 8), (0.47, 0.25, 6), (0.55, 0.74, 5), (0.68, 0.45, 8), (0.82, 0.8, 5), (0.14, 0.8, 5)] {
                inside.fill(dot(x0 + a * (x1 - x0), top + b * depth, r), with: .color(spot))
            }
        case .plain, .dusky: break
        }
    }

    private func tail(_ c: GraphicsContext, _ x: Double, _ y: Double) {
        func line(_ width: Double, _ colour: Color, _ build: (inout Path) -> Void) {
            var p = Path(); build(&p)
            c.stroke(p, with: .color(colour), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }
        func at(_ dx: Double, _ dy: Double) -> CGPoint { CGPoint(x: x + dx, y: y + dy) }
        switch look.tail {
        case .curl:
            let small = look.build == .compact
            let k = small ? 0.62 : 1
            line(21 * k, coat) {
                $0.move(to: at(6, 8))
                $0.addCurve(to: at(6 * k, -42 * k), control1: at(-22 * k, -2 * k), control2: at(-22 * k, -44 * k))
                $0.addCurve(to: at(4 * k, -22 * k), control1: at(24 * k, -40 * k), control2: at(18 * k, -18 * k))
            }
            if !small, look.marking != .plain {
                line(9, light) { $0.move(to: at(-8, -30)); $0.addCurve(to: at(11, -28), control1: at(-4, -40), control2: at(12, -40)) }
            }
        case .plume:
            var p = Path()
            p.move(to: at(12, 20))
            p.addCurve(to: at(-46, -50), control1: at(-10, 14), control2: at(-52, -6))
            p.addCurve(to: at(-12, -36), control1: at(-34, -60), control2: at(-18, -46))
            p.addCurve(to: at(18, -4), control1: at(-4, -22), control2: at(6, -10))
            p.closeSubpath()
            c.fill(p, with: .color(coat))
            var tip = Path()
            tip.move(to: at(-40, -46))
            tip.addCurve(to: at(-17, -34), control1: at(-32, -52), control2: at(-22, -42))
            tip.addCurve(to: at(-41, -33), control1: at(-26, -30), control2: at(-36, -30))
            tip.closeSubpath()
            c.fill(tip, with: .color(light))
        case .whip:
            line(11, coat) { $0.move(to: at(8, 10)); $0.addCurve(to: at(-28, -42), control1: at(-14, 4), control2: at(-28, -14)) }
            if look.marking == .blaze { line(11, light) { $0.move(to: at(-28, -35)); $0.addLine(to: at(-28, -42)) } }
        case .nub:
            c.fill(dot(x - 1, y + 12, 13, 11), with: .color(coat))
        case .pom:
            line(8, coat) { $0.move(to: at(8, 10)); $0.addCurve(to: at(-16, -24), control1: at(-8, 2), control2: at(-14, -12)) }
            c.fill(dot(x - 17, y - 32, 16), with: .color(Color(look.coat.mixed(with: look.light, 0.45))))
        }
    }
}

import SwiftUI
import WagCore

/// A small drawing kept as lines of text. Each line is one shape: `f` fills it, `e` fills it
/// leaving its holes open, `s` draws along it, and `(` keeps everything up to `)` inside it.
struct Sketch: Sendable {
    indirect enum Layer: Sendable {
        case fill(Path, RGB, holes: Bool)
        case line(Path, RGB, Double)
        case inside(Path, [Layer])
    }

    let layers: [Layer]

    init(_ source: String) {
        var open: [[Layer]] = [[]]
        var frames: [Path] = []
        for row in source.split(separator: "\n") {
            let kind = row.first ?? " "
            let words = row.split(separator: " ", maxSplits: kind == "s" ? 3 : kind == "(" ? 1 : 2)
            switch kind {
            case "f", "e":
                guard words.count == 3 else { continue }
                open[open.count - 1].append(.fill(Path(svg: String(words[2])), Self.colour(words[1]), holes: kind == "e"))
            case "s":
                guard words.count == 4 else { continue }
                open[open.count - 1].append(.line(Path(svg: String(words[3])), Self.colour(words[1]), Double(words[2]) ?? 1))
            case "(":
                guard words.count == 2 else { continue }
                frames.append(Path(svg: String(words[1])))
                open.append([])
            case ")":
                guard let frame = frames.popLast(), let inner = open.popLast() else { continue }
                open[open.count - 1].append(.inside(frame, inner))
            default: continue
            }
        }
        layers = open[0]
    }

    private static func colour(_ hex: Substring) -> RGB { RGB(UInt32(hex, radix: 16) ?? 0) }

    /// - Parameter ghost: draws the whole thing as one flat shape, for something not found yet.
    func draw(_ canvas: GraphicsContext, ghost: Color? = nil) { draw(layers, canvas, ghost) }

    private func draw(_ layers: [Layer], _ canvas: GraphicsContext, _ ghost: Color?) {
        for layer in layers {
            switch layer {
            case let .fill(path, colour, holes):
                canvas.fill(path, with: .color(ghost ?? Color(colour)), style: FillStyle(eoFill: holes))
            case let .line(path, colour, width):
                canvas.stroke(path, with: .color(ghost ?? Color(colour)), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
            case let .inside(frame, inner):
                var inside = canvas
                inside.clip(to: frame)
                draw(inner, inside, ghost)
            }
        }
    }
}

/// Something a dog brought home, or the outline of something it hasn't yet.
public struct FindView: View {
    private let id: String
    private let isGhost: Bool

    public init(_ id: String, isGhost: Bool = false) {
        self.id = id
        self.isGhost = isGhost
    }

    public var body: some View {
        Canvas { canvas, room in
            var c = canvas
            c.scaleBy(x: room.width / 100, y: room.width / 100)
            FindArt.all[id]?.draw(c, ghost: isGhost ? Color.primary : nil)
        }
        .aspectRatio(1, contentMode: .fit)
        .opacity(isGhost ? 0.14 : 1)
        .accessibilityHidden(true)
    }
}

/// Something to wear, on its own.
public struct WearView: View {
    private let wear: Wear
    private let isGhost: Bool

    public init(_ wear: Wear, isGhost: Bool = false) {
        self.wear = wear
        self.isGhost = isGhost
    }

    private static let size = CGSize(width: 124, height: 100)

    public var body: some View {
        Canvas { canvas, room in
            let top: Double = switch wear.slot {
            case .head: -126
            case .eyes: -54
            case .neck: 26
            }
            var c = canvas
            c.scaleBy(x: room.width / Self.size.width, y: room.width / Self.size.width)
            c.translateBy(x: Self.size.width / 2, y: -top)
            WearArt.all[wear]?.draw(c, ghost: isGhost ? Color.primary : nil)
        }
        .aspectRatio(Self.size.width / Self.size.height, contentMode: .fit)
        .opacity(isGhost ? 0.14 : 1)
        .accessibilityHidden(true)
    }
}

import SwiftUI
import WagCore

/// Reads the small part of SVG path language the dogs and the park are drawn in:
/// absolute M, L, H, V, C, Q and Z.
extension Path {
    public init(svg: String) {
        self.init()
        var numbers: [CGFloat] = []
        var command: Character = " "
        var pen = CGPoint.zero
        var digits = ""

        func point(_ i: Int) -> CGPoint { CGPoint(x: numbers[i], y: numbers[i + 1]) }

        func take(_ path: inout Path) {
            switch command {
            case "M" where numbers.count == 2: pen = point(0); path.move(to: pen); command = "L"
            case "L" where numbers.count == 2: pen = point(0); path.addLine(to: pen)
            case "H" where numbers.count == 1: pen.x = numbers[0]; path.addLine(to: pen)
            case "V" where numbers.count == 1: pen.y = numbers[0]; path.addLine(to: pen)
            case "C" where numbers.count == 6: pen = point(4); path.addCurve(to: pen, control1: point(0), control2: point(2))
            case "Q" where numbers.count == 4: pen = point(2); path.addQuadCurve(to: pen, control: point(0))
            default: return
            }
            numbers = []
        }

        func flush(_ path: inout Path) {
            if let value = Double(digits) { numbers.append(value); take(&path) }
            digits = ""
        }

        for character in svg {
            switch character {
            case "0"..."9": digits.append(character)
            case ".":
                if digits.contains(".") { flush(&self) }
                digits.append(character)
            case "-": flush(&self); digits = "-"
            case "Z": flush(&self); closeSubpath()
            case "M", "L", "H", "V", "C", "Q": flush(&self); command = character
            default: flush(&self)
            }
        }
        flush(&self)
    }
}

extension Color {
    public init(_ rgb: RGB) { self.init(.sRGB, red: rgb.red, green: rgb.green, blue: rgb.blue) }
}

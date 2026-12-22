import DogKit
import SwiftUI

/// Cut paper, tennis balls and wet grass.
enum Tone {
    static let ink = adaptive(0x14281F, 0xF0F6EA)
    static let paper = adaptive(0xF4F8EF, 0x12211A)
    static let card = adaptive(0xFFFFFF, 0x1C3027)
    static let soft = adaptive(0x4A6155, 0xB4C7BA)
    static let line = adaptive(0xCFDBC9, 0x365045)
    static let quiet = adaptive(0xE3ECDD, 0x274036)
    static let danger = adaptive(0xB3321F, 0xFF9C8A)

    // These stay the same day and night, always with `onBright` or white on top.
    static let ball = Color(RGB(0xDDF03F))
    static let onBright = Color(RGB(0x14281F))
    static let pine = Color(RGB(0x14281F))
    static let blush = Color(RGB(0xFFC9B8))
    static let sky = Color(RGB(0xAEE1EE))
    static let butter = Color(RGB(0xF7E08A))
    static let meadow = Color(RGB(0x8ACB6C))
    static let lilac = Color(RGB(0xDCCBF2))

    private static func adaptive(_ light: UInt32, _ dark: UInt32) -> Color {
        func colour(_ hex: UInt32) -> UIColor {
            let rgb = RGB(hex)
            return UIColor(red: rgb.red, green: rgb.green, blue: rgb.blue, alpha: 1)
        }
        let day = colour(light), night = colour(dark)
        return Color(UIColor { $0.userInterfaceStyle == .dark ? night : day })
    }
}

/// Every size grows with the reader's own text size.
extension Font {
    static func display(_ size: CGFloat, _ style: TextStyle = .title) -> Font { .custom("BagelFatOne-Regular", size: size, relativeTo: style) }
    static let wagTitle = display(42, .largeTitle)
    static let wagHeading = display(26, .title2)
    static let wagName = display(20, .title3)
    static let wagBody = Font.custom("Figtree-Medium", size: 17, relativeTo: .body)
    static let wagStrong = Font.custom("Figtree-Bold", size: 17, relativeTo: .body)
    static let wagButton = Font.custom("Figtree-ExtraBold", size: 18, relativeTo: .body)
    static let wagSmall = Font.custom("Figtree-SemiBold", size: 14, relativeTo: .subheadline)
}

extension Breed.ID {
    var breedName: String { Breed.named(self).name }
}

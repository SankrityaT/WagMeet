import DogKit
import SwiftUI

// One system for every screen, built the way Round is.
//
// Every page is the same paper with the same margin. Pictures and colour live inside a frame,
// never behind the whole screen. There are two corner sizes, one bright colour, and it only ever
// means "this is what to do next".

/// Free of the main thread, because iOS works out light or dark wherever it happens to be drawing.
nonisolated enum Tone {
    static let paper = adaptive(0xF6F7F0, 0x101A15)
    static let card = adaptive(0xFFFFFF, 0x1A2720)
    static let sunk = adaptive(0xECEFE3, 0x25342B)
    static let line = adaptive(0xE0E5D6, 0x2F4137)
    static let ink = adaptive(0x14281F, 0xEEF4E8)
    static let soft = adaptive(0x4F6157, 0xAEC0B4)
    static let faint = adaptive(0x93A096, 0x7E9186)
    static let danger = adaptive(0xB3321F, 0xFF9C8A)
    /// Switches and progress.
    static let leaf = adaptive(0x3F8C4C, 0x5FB56E)
    static let track = adaptive(0xC9D0C0, 0x44564B)
    /// Behind a dog's face, and the fence it looks over.
    static let sky = adaptive(0xDCEBEA, 0x1D3038)
    static let fence = adaptive(0xFFFFFF, 0x2A3B31)

    /// The one bright thing, always with `onBall` on it, day and night.
    static let ball = Color(RGB(0xDDF03F))
    static let onBall = Color(RGB(0x14281F))

    private static func adaptive(_ light: UInt32, _ dark: UInt32) -> Color {
        func colour(_ hex: UInt32) -> UIColor {
            let rgb = RGB(hex)
            return UIColor(red: rgb.red, green: rgb.green, blue: rgb.blue, alpha: 1)
        }
        let day = colour(light), night = colour(dark)
        return Color(UIColor { @Sendable traits in traits.userInterfaceStyle == .dark ? night : day })
    }
}

/// The only gaps there are.
nonisolated enum Space {
    static let xs: CGFloat = 4
    static let s: CGFloat = 8
    static let m: CGFloat = 12
    static let l: CGFloat = 16
    /// The edge of every page.
    static let page: CGFloat = 24
    static let xl: CGFloat = 40
}

nonisolated enum Corner {
    /// Pictures and cards.
    static let large: CGFloat = 24
    /// Things inside them.
    static let small: CGFloat = 16
}

/// One family says everything. Its heaviest weight is for titles, numbers and names, and the calmer
/// ones are for the rest. Every size grows with the reader's own text size.
extension Font {
    static func display(_ size: CGFloat, _ style: TextStyle = .title) -> Font { .custom("Figtree-ExtraBold", size: size, relativeTo: style) }
    static let wagTitle = display(34, .largeTitle)
    static let wagBig = display(30, .largeTitle)
    static let wagStat = display(23, .title2)
    static let wagName = display(17, .title3)
    static let wagHeading = Font.custom("Figtree-ExtraBold", size: 18, relativeTo: .headline)
    static let wagButton = Font.custom("Figtree-ExtraBold", size: 17, relativeTo: .body)
    static let wagStrong = Font.custom("Figtree-Bold", size: 16, relativeTo: .body)
    static let wagBody = Font.custom("Figtree-Medium", size: 16, relativeTo: .body)
    static let wagLabel = Font.custom("Figtree-Bold", size: 14, relativeTo: .subheadline)
    static let wagSmall = Font.custom("Figtree-SemiBold", size: 14, relativeTo: .subheadline)
    static let wagTiny = Font.custom("Figtree-SemiBold", size: 12.5, relativeTo: .footnote)
}

extension Breed.ID {
    var breedName: String { Breed.named(self).name }
}

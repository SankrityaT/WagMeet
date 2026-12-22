import SwiftUI
import Testing
import WagCore
@testable import DogKit

/// Colours at a grid of points in the approved drawings. "-" is empty paper.
private enum Approved {
    static let portraits: [String: [String]] = [
        "corgi": [
            "- - - CF8845 - - - - - - CF8845 - - - -",
            "- - - EFA79B CF8845 - - - - CF8845 CF8845 CF8845 - - -",
            "- - CF8845 EFA79B CF8845 - - - - CF8845 EFA79B CF8845 - - -",
            "- - CF8845 EFA79B EFA79B CF8845 - - CF8845 E19975 EFA79B CF8845 - - -",
            "- - - EFA79B EA995C E8954A E8954A FFF8EC E8954A E8954A EFA79B CF8845 - - -",
            "- - - E8954A E8954A E8954A FFF8EC FFF8EC E8954A E8954A E8954A CF8845 - - -",
            "- - - E8954A E8954A E8954A FFF8EC FFF8EC E8954A E8954A E8954A - - - -",
            "- - - E8954A E8954A FFFFFF FFF8EC FFF8EC A38761 E8954A E8954A - - - -",
            "- - - E8954A E8954A 959A8F FFF8EC FFF8EC FFF8EC EDAC6F E8954A - - - -",
            "- - - E8954A FFF8EC FFF8EC 3D4C43 14281F FFF8EC FFF8EC E8954A E8954A - - -",
            "- - - E8954A FFF8EC FFF8EC 14281F 14281F FFF8EC FFF8EC E8954A - - - -",
            "- - - - FFF8EC FFF8EC FFF8EC FFF8EC FFF8EC FFF8EC - - - - -",
            "- - - 2F6BDB 2F6BDB A9867B E8954A E8954A E8954A 2F6BDB 2F6BDB - - - -",
            "- - - E8954A E8954A 2F6BDB 2F6BDB 2F6BDB 2F6BDB 2F6BDA E8954A - - - -",
            "- - - E8954A E8954A FFF8EC F3CF45 F3CF45 FFF8EC E8954A E8954A - - - -",
            "- - E8954A E8954A E8954A FFF8EC FFF8EC FFF8EC FFF8EC E8954A E8954A E8954A - - -",
            "- - E8954A E8954A E8954A FFF8EC FFF8EC FFF8EC FFF8EC FFF8EC E8954A E8954A - - -",
            "- - E8954A E8954A E8954A FFF8EC FFF8EC FFF8EC FFF8EC FFF8EC E8954A E8954A - - -",
            "- - E8954A E8954A E8954A FFF8EC FFF8EC FFF8EC FFF8EC FFF8EC E8954A E8954A - - -",
        ],
        "husky": [
            "- - - - - - - - - - - - - - -",
            "- - - 647786 - - - - - - 647786 - - - -",
            "- - - BBB7B8 647786 - - - - 647786 E9D9D2 - - - -",
            "- - - E9D9D2 647786 - - - - 647786 E9D9D2 - - - -",
            "- - - E9D9D2 8A96A2 6F8294 6F8294 6F8294 6F8294 6F8294 E9D9D2 - - - -",
            "- - - 6F8294 6F8294 6F8294 6F8294 6F8294 6F8294 6F8294 6F8294 - - - -",
            "- - - 6F8294 F7F8F4 F7F8F4 F7F8F4 F7F8F4 F7F8F4 F7F8F4 6F8294 - - - -",
            "- - - 6F8294 F7F8F4 FFFFFF F7F8F4 F7F8F4 45564E F7F8F4 F7F8F4 - - - -",
            "- - - F7F8F4 F7F8F4 1D3027 F7F8F4 F7F8F4 F7F8F4 F7F8F4 F7F8F4 - - - -",
            "- - - F7F8F4 F7F8F4 F7F8F4 3C4C44 14281F F7F8F4 F7F8F4 F7F8F4 F7F8F4 - - -",
            "- - - F7F8F4 F7F8F4 F7F8F4 14281F 14281F F7F8F4 F7F8F4 F7F8F4 - - - -",
            "- - - - F7F8F4 F7F8F4 F7F8F4 F7F8F4 F7F8F4 F7F8F4 - - - - -",
            "- - - F2553D F2553D 9C7275 6F8294 6F8294 6F8294 F2553D F2553D - - - -",
            "- - - 6F8294 6F8294 F2553D F2553D F2553D F2553D F1553D 6F8294 - - - -",
            "- - - 6F8294 6F8294 F7F8F4 F3CF45 F3CF45 F7F8F4 6F8294 6F8294 - - - -",
            "- - 6F8294 6F8294 6F8294 F7F8F4 F7F8F4 F7F8F4 F7F8F4 6F8294 6F8294 6F8294 - - -",
            "- - 6F8294 6F8294 6F8294 F7F8F4 F7F8F4 F7F8F4 F7F8F4 F7F8F4 6F8294 6F8294 - - -",
            "- - 6F8294 6F8294 6F8294 F7F8F4 F7F8F4 F7F8F4 F7F8F4 F7F8F4 6F8294 6F8294 - - -",
            "- - 6F8294 6F8294 6F8294 F7F8F4 F7F8F4 F7F8F4 F7F8F4 F7F8F4 6F8294 6F8294 - - -",
        ],
        "shiba": [
            "- - - - - - - - - - - - - - -",
            "- - - C16F37 - - - - - - C16F37 - - - -",
            "- - - DF9478 C16F37 - - - - C16F37 EFA79B - - - -",
            "- - - EFA79B C16F37 - - - - C16F37 EFA79B - - - -",
            "- - - EFA79B DE834F D9793A D9793A D9793A D9793A D9793A EFA79B - - - -",
            "- - - D9793A D9793A D9793A D9793A D9793A D9793A D9793A D9793A - - - -",
            "- - - D9793A D9793A FCEFDC D9793A D9793A FCEFDC D9793A D9793A - - - -",
            "- - - D9793A D9793A FFFFFF D9793A D9793A 945C30 D9793A D9793A - - - -",
            "- - - D9793A D9793A 80542D D9793A D9793A D9793A D9793A D9793A - - - -",
            "- - - FCEFDC FCEFDC FCEFDC 3D4A40 14281F FCEFDC FCEFDC FCEFDC FCEFDC - - -",
            "- - - FCEFDC FCEFDC FCEFDC 14281F 14281F FCEFDC FCEFDC FCEFDC - - - -",
            "- - - - FCEFDC FCEFDC FCEFDC FCEFDC FCEFDC FCEFDC - - - - -",
            "- - - 167A8B 167A8B 967855 D9793A D9793A D9793A 167A8B 167A8B - - - -",
            "- - - D9793A D9793A 167A8B 167A8B 167A8B 167A8B 16798A D9793A - - - -",
            "- - - D9793A D9793A FCEFDC F3CF45 F3CF45 FCEFDC D9793A D9793A - - - -",
            "- - D9793A D9793A D9793A FCEFDC FCEFDC FCEFDC FCEFDC D9793A D9793A D9793A - - -",
            "- - D9793A D9793A D9793A FCEFDC FCEFDC FCEFDC FCEFDC FCEFDC D9793A D9793A - - -",
            "- - D9793A D9793A D9793A FCEFDC FCEFDC FCEFDC FCEFDC FCEFDC D9793A D9793A - - -",
            "- - D9793A D9793A D9793A FCEFDC FCEFDC FCEFDC FCEFDC FCEFDC D9793A D9793A - - -",
        ],
        "golden": [
            "- - - - - - - - - - - - - - -",
            "- - - - - - - - - - - - - - -",
            "- - - - - - - - - - - - - - -",
            "- - - - - - - - - - - - - - -",
            "- - - - - E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B BA914E - - - -",
            "- - BA924F BA924F BA924F E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B BA924F BA924F - - -",
            "- - BA924F BA924F E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B BA924F BA924F - - -",
            "- - BA924F BA924F E3AC5B FFFFFF E3AC5B E3AC5B 9A7D45 E3AC5B C69952 BA924F BA924F - -",
            "- - BA924F BA924F E3AC5B 85703F E4AE5F EEC683 E3AC5B E3AC5B E3AC5B BA924F BA924F - -",
            "- - BA924F E3AC5B E3AC5B F6D9A2 3C4636 14281F F6D9A2 E3AC5B E3AC5B BA924F BA914F - -",
            "- - - E3AC5B E3AC5B F6D9A2 14281F 14281F F6D9A2 E3AC5B E3AC5B - - - -",
            "- - - - E3AC5B E3AC5B F6D9A2 F6D9A2 E3AC5B E3AC5B - - - - -",
            "- - - 1E8C5A 1E8C5A 9FA15A E3AC5B E3AC5B E3AC5B 1E8C5A 1E8C5A - - - -",
            "- - - E3AC5B E3AC5B 1E8C5A 1E8C5A 1E8C5A 1E8C5A 1E8C59 E3AC5B - - - -",
            "- - - E3AC5B E3AC5B E3AC5B F3CF45 F3CF45 E3AC5B E3AC5B E3AC5B - - - -",
            "- - E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B - - -",
            "- - E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B - - -",
            "- - E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B - - -",
            "- - E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B E3AC5B - - -",
        ],
        "dalmatian": [
            "- - - - - - - - - - - - - - -",
            "- - - - - - - - - - - - - - -",
            "- - - - - - - - - - - - - - -",
            "- - - - - - - - - - - - - - -",
            "- - - - - F8F7F2 F8F7F2 2A2B2C F8F7F2 F8F7F2 292A2B - - - -",
            "- - 2A2B2C 2A2B2C 2A2B2C 8A8A88 F8F7F2 F8F7F2 F8F7F2 F8F7F2 2A2B2C 2A2B2C - - -",
            "- - 2A2B2C 2A2B2C F8F7F2 F8F7F2 F8F7F2 F8F7F2 F8F7F2 B7B6B3 2A2B2C 2A2B2C - - -",
            "- - 2A2B2C 2A2B2C F8F7F2 FFFFFF F8F7F2 F8F7F2 A8AFA8 F8F7F2 A9A8A6 2A2B2C 2A2B2C - -",
            "- - 2A2B2C 2A2B2C F8F7F2 919A93 F8F7F2 FCFCFA F8F7F2 F8F7F2 F8F7F2 2A2B2C - - -",
            "- - 2A2B2C 2A2B2C F8F7F2 FFFFFF 3D4D46 14281F FFFFFF F8F7F2 6C6D6B 2A2B2C - - -",
            "- - - F8F7F2 F8F7F2 FFFFFF 14281F 14281F FFFFFF F8F7F2 F8F7F2 - - - -",
            "- - - - F8F7F2 F8F7F2 FFFFFF FFFFFF F8F7F2 F8F7F2 - - - - -",
            "- - - F2553D F2553D F6C0B3 F8F7F2 F8F7F2 F8F7F2 F2553D F2553D - - - -",
            "- - - F8F7F2 F8F7F2 F2553D F2553D F2553D F2553D F2553D F8F7F2 - - - -",
            "- - - F8F7F2 F8F7F2 F8F7F2 F3CF45 F3CF45 F8F7F2 F8F7F2 ACACAA - - - -",
            "- - F8F7F2 2A2B2C F8F7F2 F8F7F2 F8F7F2 F8F7F2 F8F7F2 F8F7F2 F8F7F2 F8F7F2 - - -",
            "- - F8F7F2 F8F7F2 F8F7F2 F8F7F2 F8F7F2 F8F7F2 F8F7F2 F8F7F2 F8F7F2 F8F7F2 - - -",
            "- - F8F7F2 F8F7F2 F8F7F2 F8F7F2 2A2B2C F8F7F2 F8F7F2 F8F7F2 F8F7F2 F8F7F2 - - -",
            "- - F8F7F2 F8F7F2 F8F7F2 F8F7F2 F8F7F2 F8F7F2 F8F7F2 F8F7F2 F8F7F2 F8F7F2 - - -",
        ]
    ]
}

private struct Picture {
    let width: Int, height: Int
    private let bytes: [UInt8]

    @MainActor init?(_ view: some View) {
        guard let image = ImageRenderer(content: view).cgImage else { return nil }
        width = image.width
        height = image.height
        var data = [UInt8](repeating: 0, count: width * height * 4)
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: &data, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: space,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        bytes = data
    }

    subscript(x: Int, y: Int) -> (r: Int, g: Int, b: Int, a: Int) {
        let i = (y * width + x) * 4
        return (Int(bytes[i]), Int(bytes[i + 1]), Int(bytes[i + 2]), Int(bytes[i + 3]))
    }

    /// The box holding everything drawn.
    var ink: CGRect {
        var box = CGRect.null
        for y in 0..<height { for x in 0..<width where self[x, y].a > 128 { box = box.union(CGRect(x: x, y: y, width: 1, height: 1)) } }
        return box
    }
}

@Suite("Dogs") @MainActor
struct Dogs {
    @Test(arguments: ["corgi", "husky", "shiba", "golden", "dalmatian"])
    func matchTheApprovedDrawings(_ breed: String) throws {
        let picture = try #require(Picture(DogView(Breed.named(breed).look, pose: .portrait, frozen: true).frame(width: 180, height: 234)))
        #expect(picture.width == 180 && picture.height == 234)
        var right = 0, total = 0, wrong: [String] = []
        for (row, line) in try #require(Approved.portraits[breed]).enumerated() {
            for (column, want) in line.split(separator: " ").enumerated() {
                let x = 10 + column * 12, y = 12 + row * 12, got = picture[x, y]
                total += 1
                let same: Bool
                if want == "-" { same = got.a < 60 } else {
                    let hex = Int(want, radix: 16)!
                    same = got.a > 200 && abs(got.r - hex >> 16) < 34 && abs(got.g - (hex >> 8 & 255)) < 34 && abs(got.b - (hex & 255)) < 34
                }
                if same { right += 1 } else { wrong.append("(\(x),\(y)) want \(want) got \(String(format: "%02X%02X%02X/%d", got.r, got.g, got.b, got.a))") }
            }
        }
        #expect(Double(right) / Double(total) > 0.94, "\(right) of \(total): \(wrong.prefix(12).joined(separator: ", "))")
    }

    @Test(arguments: Breed.all)
    func everyBreedStandsInsideItsFrame(_ breed: Breed) throws {
        let picture = try #require(Picture(DogView(breed.look, shadow: 0, frozen: true).frame(width: 290, height: 232)))
        let ink = picture.ink
        #expect(ink.minX >= 0 && ink.minY > 0 && ink.maxX < 290 && ink.maxY < 232, "\(breed.name) \(ink)")
        #expect(ink.width > 120 && ink.height > 100)
        #expect(abs(ink.maxY - 218) < 4, "feet on the ground: \(ink.maxY)")
    }

    @Test func everyCombinationDraws() throws {
        for ears in DogLook.Ears.allCases { for marking in DogLook.Marking.allCases { for tail in DogLook.Tail.allCases {
            let build: DogLook.Build = tail == .nub ? .low : tail == .curl ? .compact : .tall
            let look = DogLook(coat: RGB(0x8A5A3C), ears: ears, marking: marking, tail: tail, build: build)
            #expect(Picture(DogView(look, mood: .happy, ribbon: true, frozen: true).frame(width: 145, height: 116)) != nil)
        } } }
    }
}

@Suite("Motion")
struct Motion {
    @Test func staysGentleAndNeverBreaks() {
        for i in 0..<4000 {
            let m = DogMotion.at(Double(i) * 0.031, seed: i % 7, joy: 1, trotting: i % 2 == 0)
            #expect(m.eyes > 0.05 && m.eyes <= 1 && abs(m.tail) <= 14 && abs(m.stride) <= 24 && abs(m.ear) <= 9)
        }
    }
    @Test func lessMotionOnlyBlinks() {
        var blinked = false
        for i in 0..<2000 {
            let m = DogMotion.at(Double(i) * 0.02, trotting: true, calm: true)
            #expect(m.bob == 0 && m.tail == 0 && m.stride == 0 && m.tilt == 0)
            if m.eyes < 0.5 { blinked = true }
        }
        #expect(blinked)
    }
    @Test func paths() {
        #expect(Path(svg: "M0,0H10V10L0,10Z").boundingRect == CGRect(x: 0, y: 0, width: 10, height: 10))
        #expect(Path(svg: "M-5,-5L5-5 5,5").boundingRect == CGRect(x: -5, y: -5, width: 10, height: 10))
    }
}

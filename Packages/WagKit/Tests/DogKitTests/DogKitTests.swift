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

/// Colours at a grid of points in the approved drawings of finds.
private enum ApprovedFinds {
    static let grids: [String: [String]] = [
        "stick": [
            "- - - - - - - - -",
            "- - - - - - - A47857 -",
            "- - - - - - AC774F E0BE94 -",
            "- - - 8A5A3C - B07B52 8A5A3C - -",
            "- - - - B07B52 89593B - - -",
            "- - 8A5A3C 8A5A3C 6B432B - - - -",
            "- 8A5A3C 8A5A3C - - - - - -",
            "- - - - - - - - -",
            "- - - - - - - - -",
        ],
        "frisbee": [
            "- - - - - - - - -",
            "- - - - - - - - -",
            "- - - - - - - - -",
            "- - F2553D F2553D CC3B27 CC3B27 F2553D F2553D -",
            "- F2553D CC3B27 F2553D F2553D F2553D F2553D F2553D -",
            "- F2553D E6634D F2553D F2553D F2553D F2553D - -",
            "- CB3B27 F2553D F2553D F2553D CC3B27 - - -",
            "- - - - - - - - -",
            "- - - - - - - - -",
        ],
        "duck": [
            "- - - - - - - - -",
            "- - - F3CF45 - - - - -",
            "- - F3CF45 F3CF45 F3CF45 - - - -",
            "- F28A2E F3CF45 F3CF45 F3CF45 - - - -",
            "- - F3CF45 F3CF45 F3CF45 - F3CE44 F3CF45 -",
            "- - F3CF45 F3CF45 CF9F24 CF9F24 F3CF45 F3CF45 -",
            "- - F3CF45 F3CF45 F3CF45 CF9F24 F3CF45 - -",
            "- - - CF9F24 CF9F24 CF9F24 - - -",
            "- - - - - - - - -",
        ],
        "clover": [
            "- - - - - - - - -",
            "- - - - - - - - -",
            "- - - 4E9F5E 4E9F5E 4E9F5E - - -",
            "- - 4E9F5E 4E9F5E 7DC075 4E9F5E 4E9F5E - -",
            "- - 4E9F5E 4E9F5E 358049 72B870 4E9F5E - -",
            "- - 4E9F5E 4E9F5E 4E9F5E 4E9F5E 4E9F5E - -",
            "- - - 4E9F5E 4E9F5E 4E9F5E - - -",
            "- - - - - 36804A - - -",
            "- - - - - - - - -",
        ],
        "sock": [
            "- - - - - - - - -",
            "- - - F2553D F2553D F2553D - - -",
            "- - - FFF9EE FFF9EE FFF9EE - - -",
            "- - - 2F6BDB 2F6BDB 2F6BDB - - -",
            "- - - 2F6BDB 2F6BDB 2F6BDB - - -",
            "- - - FFF9EE FFF9EE FFF9EE FFF9EE - -",
            "- - - F2553D FFF9EE FFF9EE F2553D F2553D -",
            "- - - EFA08D FFF9EE FFF9EE F2553D F2553D -",
            "- - - - - - - - -",
        ],
        "bottle": [
            "- - - - - C99C6C - - -",
            "- - - - - A8DDD2 C99C6C - -",
            "- - - - 91CDC1 A8DDD2 - - -",
            "- - - A8DDD2 A8DDD2 A8DDD2 - - -",
            "- - A7DCD1 FFF9EE EADBC0 A8DDD2 - - -",
            "- - FFFFFF B9A98B FFF9EE A8DDD2 - - -",
            "- 7FC0B4 FFF9EE FFF9EE F9F7EC 7FC0B4 - - -",
            "- - A8DDD2 A8DDD2 A8DDD2 - - - -",
            "- - - - 7EC0B3 - - - -",
        ],
        "torch": [
            "- - - - - - - - -",
            "FBE796 - - - - - - - -",
            "FBE796 FFF2BD - - E6624C - - - -",
            "FBE796 FFF2BD FFF2BD FFE88F CC3B27 - - - -",
            "FBE796 FBE796 FFE78E FF8A73 F2553D FFF9EE - - -",
            "- - - - 9D2B1B F2553D F2553D F2553D -",
            "- - - - - - B93826 F2553D -",
            "- - - - - - - - -",
            "- - - - - - - - -",
        ],
        "fallen_star": [
            "- - F9E9A6 - - - - - -",
            "- F9E9A6 - F9E9A6 - - - - -",
            "- - F9E8A6 - - - - - -",
            "- F9E9A6 - - F3CF45 - - - -",
            "- - - - FFE88F FFE88F F3CF45 - -",
            "- - CF9E24 F3CF45 14281F 828253 F3CF45 - -",
            "- - - - F3CF45 F3CF45 F3CF45 - -",
            "- - - - F3CF45 - - - -",
            "- - - - - - - - -",
        ],
        "bauble": [
            "- - - - CE9F24 - - - -",
            "- - - - EBCA62 - - - -",
            "- - - F2553D F2553D F2553D - - -",
            "- - F2553D FEF1F0 F2553D F2553D F2553D - -",
            "- F1553D F2553D F2553D F2553D F2553D F2553D - -",
            "- - FBE9AE FFF9EE FFF9EE FFF9EE F3CF45 - -",
            "- - F2553D F2553D F2553D F2553D F2553D - -",
            "- - - F2553D F2553D CC3B27 - - -",
            "- - - - - - - - -",
        ],
        "bell": [
            "- - - - - - - - -",
            "- - F2553D - CC3B27 - F2553D - -",
            "- - F2553D F3CF45 F3CF45 F3CF45 F2553D - -",
            "- - F3CF45 FEFBF0 F3CF45 F3CF45 F3CF45 - -",
            "- F3CE44 F3CF45 F3CF45 F3CF45 F3CF45 F3CF45 - -",
            "- - F3CF45 F1CC43 D9AC2C F3CF45 F3CF45 - -",
            "- - F3CF45 F3CF45 13271E F3CF45 EBC43D - -",
            "- - - E8C03A 14281F CF9F24 - - -",
            "- - - - - - - - -",
        ],
        "key": [
            "- - - - - - - - -",
            "- - - - - - - - -",
            "- E9C03A F3CF45 F3CF45 F3CF45 - - - -",
            "- F3CF45 - - F3CF45 - - - -",
            "- F2CD44 F3CF45 F3CF45 F3CF45 - - - -",
            "- - CF9F24 CF9F24 - F3CF45 FDE588 - -",
            "- - - - - - F3CF45 F3CF45 -",
            "- - - - - - - - -",
            "- - - - - - - - -",
        ],
        "snowflake": [
            "- - - - - - - - -",
            "- - - - DDF2FA - - - -",
            "- - D7EEF8 - DDF2FA - 8DC4DB - -",
            "- - BEE1EF - DDF2FA - 9FCEE2 - -",
            "- - - - FFFFFF - - - -",
            "- - DDF2FA - DDF2FA - C5E4F0 - -",
            "- - DDF2FA - DDF2FA - 8EC4DB - -",
            "- - - - DDF2FA - - - -",
            "- - - - - - - - -",
        ],
    ]
}

@Suite("Finds and clothes") @MainActor
struct Things {
    @Test(arguments: ["stick", "frisbee", "duck", "clover", "sock", "bottle", "torch", "fallen_star", "bauble", "bell", "key", "snowflake"])
    func matchTheApprovedDrawings(_ id: String) throws {
        let picture = try #require(Picture(FindView(id).frame(width: 100, height: 100)))
        var right = 0, total = 0, wrong: [String] = []
        for (row, line) in try #require(ApprovedFinds.grids[id]).enumerated() {
            for (column, want) in line.split(separator: " ").enumerated() {
                let x = 6 + column * 11, y = 6 + row * 11, got = picture[x, y]
                total += 1
                let same: Bool
                if want == "-" { same = got.a < 128 } else {
                    let hex = Int(want, radix: 16)!
                    same = got.a > 128 && abs(got.r - hex >> 16) < 40 && abs(got.g - (hex >> 8 & 255)) < 40 && abs(got.b - (hex & 255)) < 40
                }
                if same { right += 1 } else { wrong.append("(\(x),\(y)) want \(want) got \(String(format: "%02X%02X%02X/%d", got.r, got.g, got.b, got.a))") }
            }
        }
        #expect(Double(right) / Double(total) > 0.9, "\(right) of \(total): \(wrong.prefix(12).joined(separator: ", "))")
    }

    @Test func everythingInTheCatalogueIsDrawn() throws {
        #expect(Set(FindArt.all.keys) == Set(Finds.all.map(\.id)))
        #expect(Set(WearArt.all.keys) == Set(Wear.allCases))
        for find in Finds.all {
            let ink = try #require(Picture(FindView(find.id).frame(width: 100, height: 100))).ink
            #expect(ink.width > 35 && ink.height > 35, "\(find.id) \(ink)")
            #expect(Picture(FindView(find.id, isGhost: true).frame(width: 40, height: 40)) != nil)
        }
    }

    @Test(arguments: Breed.all) func clothesGoOnEveryDog(_ breed: Breed) throws {
        for slot in Wear.Slot.allCases { for wear in Wear.allCases where wear.slot == slot {
            let bare = try #require(Picture(DogView(breed.look, pose: .portrait, frozen: true).frame(width: 90, height: 117)))
            let dressed = try #require(Picture(DogView(breed.look, pose: .portrait, wearing: [wear], frozen: true).frame(width: 90, height: 117)))
            var changed = 0
            for y in 0..<117 { for x in 0..<90 where bare[x, y] != dressed[x, y] { changed += 1 } }
            #expect(changed > 150, "\(wear) on \(breed.name) changes \(changed)")
        } }
    }

    @Test(arguments: Breed.all) func theMouthIsOnTheFace(_ breed: Breed) {
        let mouth = DogView.mouth(of: breed.look)
        #expect((0.5...0.75).contains(mouth.x) && (0.3...0.75).contains(mouth.y), "\(breed.name) \(mouth)")
    }
}

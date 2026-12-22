import Foundation

/// A colour as it travels in a tag: three bytes, nothing else.
public struct RGB: Codable, Hashable, Sendable {
    public var hex: UInt32

    public init(_ hex: UInt32) { self.hex = hex & 0xFFFFFF }

    public init(from decoder: any Decoder) throws {
        self.init(try decoder.singleValueContainer().decode(UInt32.self))
    }

    public func encode(to encoder: any Encoder) throws {
        var box = encoder.singleValueContainer()
        try box.encode(hex)
    }

    public var red: Double { Double((hex >> 16) & 0xFF) / 255 }
    public var green: Double { Double((hex >> 8) & 0xFF) / 255 }
    public var blue: Double { Double(hex & 0xFF) / 255 }

    public func mixed(with other: RGB, _ amount: Double) -> RGB {
        func channel(_ a: Double, _ b: Double) -> UInt32 {
            UInt32(((a + (b - a) * min(max(amount, 0), 1)) * 255).rounded())
        }
        return RGB(channel(red, other.red) << 16 | channel(green, other.green) << 8 | channel(blue, other.blue))
    }
}

/// How a dog is drawn. Every dog in the app comes from these few traits. There are no photos
/// anywhere in WagMeet: no faces, no backgrounds, no location hidden inside an image.
public struct DogLook: Codable, Hashable, Sendable {
    public enum Ears: String, Codable, CaseIterable, Sendable { case pointy, big, floppy, long, folded, curly, tufted }
    public enum Marking: String, Codable, CaseIterable, Sendable { case plain, blaze, mask, spots, tan, cream, muzzle, dusky }
    public enum Tail: String, Codable, CaseIterable, Sendable { case curl, plume, whip, nub, pom }
    public enum Build: String, Codable, CaseIterable, Sendable { case low, compact, medium, tall }
    public enum Coat: String, Codable, CaseIterable, Sendable { case smooth, fluffy }

    public var coat: RGB
    public var light: RGB
    public var ears: Ears
    public var marking: Marking
    public var tail: Tail
    public var build: Build
    public var fur: Coat
    public var collar: RGB
    public var blueEyes: Bool

    public init(coat: RGB, light: RGB = RGB(0xFFF9EE), ears: Ears, marking: Marking, tail: Tail,
                build: Build, fur: Coat = .smooth, collar: RGB = RGB(0xF2553D), blueEyes: Bool = false) {
        self.coat = coat
        self.light = light
        self.ears = ears
        self.marking = marking
        self.tail = tail
        self.build = build
        self.fur = fur
        self.collar = collar
        self.blueEyes = blueEyes
    }
}

/// A starting point, so most people are one tap from something that looks like their dog.
public struct Breed: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let look: DogLook

    public static let mixID = "mix"

    public static func named(_ id: String) -> Breed { all.first { $0.id == id } ?? all[0] }

    public static let all: [Breed] = [
        Breed(id: mixID, name: "One of a kind", look: DogLook(coat: RGB(0xE8954A), ears: .floppy, marking: .blaze, tail: .whip, build: .medium)),
        Breed(id: "beagle", name: "Beagle", look: DogLook(coat: RGB(0xA9632F), light: RGB(0xFBF6EC), ears: .long, marking: .blaze, tail: .whip, build: .medium, collar: RGB(0x1E8C5A))),
        Breed(id: "corgi", name: "Corgi", look: DogLook(coat: RGB(0xE8954A), light: RGB(0xFFF8EC), ears: .big, marking: .blaze, tail: .nub, build: .low, collar: RGB(0x2F6BDB))),
        Breed(id: "dachshund", name: "Dachshund", look: DogLook(coat: RGB(0x4A332D), light: RGB(0xC9793F), ears: .long, marking: .tan, tail: .whip, build: .low, collar: RGB(0xF0C62E))),
        Breed(id: "dalmatian", name: "Dalmatian", look: DogLook(coat: RGB(0xF8F7F2), light: RGB(0xFFFFFF), ears: .floppy, marking: .spots, tail: .whip, build: .tall)),
        Breed(id: "golden", name: "Golden retriever", look: DogLook(coat: RGB(0xE3AC5B), light: RGB(0xF6D9A2), ears: .floppy, marking: .muzzle, tail: .plume, build: .tall, collar: RGB(0x1E8C5A))),
        Breed(id: "husky", name: "Husky", look: DogLook(coat: RGB(0x6F8294), light: RGB(0xF7F8F4), ears: .pointy, marking: .mask, tail: .curl, build: .tall, blueEyes: true)),
        Breed(id: "lab", name: "Labrador", look: DogLook(coat: RGB(0x5B4238), light: RGB(0x7A5B4E), ears: .floppy, marking: .plain, tail: .whip, build: .tall, collar: RGB(0x2F6BDB))),
        Breed(id: "poodle", name: "Poodle", look: DogLook(coat: RGB(0xB9785A), light: RGB(0xCF9478), ears: .curly, marking: .plain, tail: .pom, build: .medium, collar: RGB(0x2F6BDB))),
        Breed(id: "pug", name: "Pug", look: DogLook(coat: RGB(0xE6CDA3), light: RGB(0xE6CDA3), ears: .folded, marking: .dusky, tail: .curl, build: .compact, collar: RGB(0x7B5BD6))),
        Breed(id: "samoyed", name: "Samoyed", look: DogLook(coat: RGB(0xFBFAF5), light: RGB(0xFFFFFF), ears: .tufted, marking: .plain, tail: .plume, build: .medium, fur: .fluffy, collar: RGB(0xE86FA0))),
        Breed(id: "shiba", name: "Shiba inu", look: DogLook(coat: RGB(0xD9793A), light: RGB(0xFCEFDC), ears: .pointy, marking: .cream, tail: .curl, build: .medium, collar: RGB(0x167A8B))),
    ]
}

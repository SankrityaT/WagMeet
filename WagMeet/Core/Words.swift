import DogKit
import UIKit

/// What to call the thing in your hand.
enum Here {
    static var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }
    /// By name.
    static var device: String { isPad ? "iPad" : "iPhone" }
    /// In passing.
    static var phone: String { isPad ? "iPad" : "phone" }
}

/// How things are said. One place, one voice.
extension DogTag.Play {
    var word: String {
        switch self {
        case .chase: "Chase"
        case .wrestle: "Wrestling"
        case .fetch: "Fetch"
        case .swim: "Swimming"
        case .sniff: "Long sniffs"
        case .nap: "Napping"
        }
    }
    /// After "loves".
    var loved: String { self == .chase ? "a chase" : word.lowercased() }
}

extension DogTag.Space {
    var word: String {
        switch self {
        case .easygoing: "Says hi to everyone"
        case .slowHello: "Likes a slow hello"
        case .needsSpace: "Needs space"
        }
    }
    var detail: String {
        switch self {
        case .easygoing: "Happy to meet most dogs."
        case .slowHello: "Give it a minute, then all good."
        case .needsSpace: "Wears a yellow ribbon so people know to ask first."
        }
    }
}

extension Shots {
    /// "March 2027"
    var word: String { begins.formatted(.dateTime.month(.wide).year()) }
    func words(_ now: Date) -> String { areGood(now) ? "Shots good until \(word)" : "Shots were good until \(word)" }
}

extension DogTag.Treats {
    var word: String {
        switch self {
        case .fine: "Treats welcome"
        case .askFirst: "Ask before treats"
        case .noThanks: "No treats, please"
        }
    }
}

extension DogTag.Age {
    var word: String {
        switch self {
        case .puppy: "Puppy"
        case .young: "Young"
        case .grown: "Grown up"
        case .senior: "Senior"
        }
    }
}

extension WalkNote.Hello {
    var word: String {
        switch self {
        case .hi: "Hi there!"
        case .missYou: "We miss you"
        case .seeYouThere: "See you there"
        case .goodWalk: "Good walk today"
        }
    }
}

extension Wear {
    var name: String {
        switch self {
        case .beanie: "Pom-pom hat"
        case .flowerCrown: "Flower crown"
        case .partyHat: "Party hat"
        case .leafHat: "A leaf"
        case .starBoppers: "Star boppers"
        case .shades: "Sunglasses"
        case .heartSpecs: "Heart glasses"
        case .goggles: "Goggles"
        case .bandana: "Red bandana"
        case .bowTie: "Bow tie"
        case .rosette: "Best in park"
        case .scarf: "Long scarf"
        }
    }

    /// How to earn it, and how close you are.
    func terms(_ so: (have: Int, need: Int)) -> String {
        let ask = switch rule {
        case .yours: "Yours from the start"
        case let .walks(count): count == 1 ? "Go on your first walk" : "Go on \(count) walks"
        case .pack: "Add a dog to the pack"
        case let .company(count): "Walk with \(count) different dogs"
        case let .set(id): "Find all six \(Self.things[id] ?? "things in a set")"
        }
        return so.need > 1 ? "\(ask). You're at \(so.have)." : ask
    }

    private static let things = ["sticks": "sticks", "toys": "toys", "trees": "things from the trees", "lost": "lost things", "dark": "things after dark", "cold": "cold day things"]
}

extension Wear.Slot {
    var word: String {
        switch self {
        case .head: "Head"
        case .eyes: "Eyes"
        case .neck: "Neck"
        }
    }
}

extension FindSet {
    /// Why something hasn't turned up yet.
    var hint: String {
        switch when {
        case .any: "It's out there somewhere. Every walk of ten minutes or more turns something up."
        case .evening: "Only turns up on walks after five in the evening."
        case .winter: "Only turns up in winter."
        }
    }
}

extension Int {
    /// "1 walk", "2 walks".
    func of(_ one: String, _ many: String? = nil) -> String { "\(self) \(self == 1 ? one : many ?? one + "s")" }
    /// Minutes after midnight, said the way this phone says it.
    var clockTime: String { (Calendar.current.date(bySettingHour: self / 60, minute: self % 60, second: 0, of: .now) ?? .now).clock }
}

extension DogTag {
    var plainSummary: String { "\(age.word) \(breed == Breed.mixID ? "one of a kind" : breed.breedName.lowercased())" }
}

extension [Friend] {
    /// "Bean", "Bean and Mochi", "Bean, Mochi and 3 more".
    var names: String {
        switch count {
        case 0: ""
        case 1: self[0].tag.name
        case 2: "\(self[0].tag.name) and \(self[1].tag.name)"
        case 3: "\(self[0].tag.name), \(self[1].tag.name) and \(self[2].tag.name)"
        default: "\(self[0].tag.name), \(self[1].tag.name) and \(count - 2) more"
        }
    }
}

extension Date {
    var clock: String { formatted(date: .omitted, time: .shortened) }

    /// "today", "yesterday", or the date.
    func dayWord(_ now: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDate(self, inSameDayAs: now) { return "today" }
        if let before = calendar.date(byAdding: .day, value: -1, to: now), calendar.isDate(self, inSameDayAs: before) { return "yesterday" }
        return formatted(.dateTime.day().month(.wide))
    }
}

extension String {
    /// "yesterday at the canal" at the start of a line.
    var asOpening: String { prefix(1).uppercased() + dropFirst() }
}

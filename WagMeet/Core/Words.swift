import DogKit
import Foundation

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
}

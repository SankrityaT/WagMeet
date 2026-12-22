import Foundation

/// Everything one phone tells another about a dog. This is the whole list, on purpose:
/// nothing here says who the human is, how to reach them, or where they live.
public struct DogTag: Codable, Hashable, Sendable {
    public enum Play: String, Codable, CaseIterable, Sendable { case chase, wrestle, fetch, swim, sniff, nap }
    public enum Space: String, Codable, CaseIterable, Sendable { case easygoing, slowHello, needsSpace }
    public enum Treats: String, Codable, CaseIterable, Sendable { case fine, askFirst, noThanks }
    public enum Age: String, Codable, CaseIterable, Sendable { case puppy, young, grown, senior }

    public var name: String
    public var breed: String
    public var age: Age
    public var look: DogLook
    public var plays: Set<Play>
    public var space: Space
    public var treats: Treats

    public static let maxName = 18
    public static let maxPlays = 3

    public init(name: String, breed: String = Breed.mixID, age: Age = .grown, look: DogLook,
                plays: Set<Play> = [], space: Space = .easygoing, treats: Treats = .askFirst) {
        self.name = name
        self.breed = breed
        self.age = age
        self.look = look
        self.plays = plays
        self.space = space
        self.treats = treats
    }

    /// A tag from another phone is untrusted input. Anything out of shape is trimmed or refused.
    public func cleaned() -> DogTag? {
        guard NameFilter.check(name) == .ok else { return nil }
        var tag = self
        tag.name = NameFilter.tidy(name)
        if !Breed.all.contains(where: { $0.id == breed }) { tag.breed = Breed.mixID }
        tag.plays = Set(Play.allCases.filter(plays.contains).prefix(Self.maxPlays))
        return tag
    }
}

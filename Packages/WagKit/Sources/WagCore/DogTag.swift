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
    /// What the dog has on. Friends see the outfit your dog was wearing when they met.
    public var wearing: [Wear]

    public static let maxName = 18
    public static let maxPlays = 3

    public init(name: String, breed: String = Breed.mixID, age: Age = .grown, look: DogLook,
                plays: Set<Play> = [], space: Space = .easygoing, treats: Treats = .askFirst, wearing: [Wear] = []) {
        self.name = name
        self.breed = breed
        self.age = age
        self.look = look
        self.plays = plays
        self.space = space
        self.treats = treats
        self.wearing = Wear.tidy(wearing)
    }

    private enum CodingKeys: String, CodingKey { case name, breed, age, look, plays, space, treats, wearing }

    /// Clothes this version has never heard of are left out, so a newer phone can still be sniffed.
    public init(from decoder: any Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        name = try box.decode(String.self, forKey: .name)
        breed = try box.decode(String.self, forKey: .breed)
        age = try box.decode(Age.self, forKey: .age)
        look = try box.decode(DogLook.self, forKey: .look)
        plays = try box.decode(Set<Play>.self, forKey: .plays)
        space = try box.decode(Space.self, forKey: .space)
        treats = try box.decode(Treats.self, forKey: .treats)
        let worn = (try? box.decodeIfPresent([String].self, forKey: .wearing)) ?? []
        wearing = Wear.tidy(worn.prefix(12).compactMap(Wear.init(rawValue:)))
    }

    /// A tag from another phone is untrusted input. Anything out of shape is trimmed or refused.
    public func cleaned() -> DogTag? {
        guard NameFilter.check(name) == .ok else { return nil }
        var tag = self
        tag.name = NameFilter.tidy(name)
        if !Breed.all.contains(where: { $0.id == breed }) { tag.breed = Breed.mixID }
        tag.plays = Set(Play.allCases.filter(plays.contains).prefix(Self.maxPlays))
        tag.wearing = Wear.tidy(wearing)
        return tag
    }
}

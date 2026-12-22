import Foundation

/// Something your dog can put on. Earned by walking, never bought.
public enum Wear: String, Codable, CaseIterable, Identifiable, Sendable {
    case beanie, flowerCrown, partyHat, leafHat, starBoppers
    case shades, heartSpecs, goggles
    case bandana, bowTie, rosette, scarf

    public enum Slot: String, CaseIterable, Sendable { case head, eyes, neck }

    /// How it is earned.
    public enum Rule: Equatable, Sendable { case yours, walks(Int), pack(Int), company(Int), set(String) }

    public var id: String { rawValue }

    public var slot: Slot {
        switch self {
        case .beanie, .flowerCrown, .partyHat, .leafHat, .starBoppers: .head
        case .shades, .heartSpecs, .goggles: .eyes
        case .bandana, .bowTie, .rosette, .scarf: .neck
        }
    }

    public var rule: Rule {
        switch self {
        case .bandana: .yours
        case .bowTie: .walks(1)
        case .flowerCrown: .walks(5)
        case .beanie: .walks(10)
        case .shades: .walks(20)
        case .rosette: .walks(30)
        case .partyHat: .pack(1)
        case .heartSpecs: .company(5)
        case .goggles: .set("sticks")
        case .leafHat: .set("trees")
        case .starBoppers: .set("dark")
        case .scarf: .set("cold")
        }
    }

    /// One thing in each place, in a steady order, whatever arrived.
    static func tidy(_ items: [Wear]) -> [Wear] {
        Slot.allCases.compactMap { slot in items.first { $0.slot == slot } }
    }
}

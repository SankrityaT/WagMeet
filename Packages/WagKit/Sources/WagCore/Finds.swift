import Foundation

/// Something a dog might bring home from a walk.
public struct Find: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    /// What your dog has to say about it.
    public let words: String
    public let isRare: Bool

    init(_ id: String, _ name: String, _ words: String, rare: Bool = false) {
        self.id = id
        self.name = name
        self.words = words
        isRare = rare
    }
}

public struct FindSet: Identifiable, Hashable, Sendable {
    public enum When: Sendable { case any, evening, winter }
    public let id: String
    public let name: String
    public let words: String
    public let when: When
    public let finds: [Find]

    public func isOut(evening: Bool, winter: Bool) -> Bool {
        switch when {
        case .any: true
        case .evening: evening
        case .winter: winter
        }
    }
}

/// The whole collection. Nothing here is for sale, and nothing is lost by staying in.
public enum Finds {
    public static let sets: [FindSet] = [
        FindSet(id: "sticks", name: "Sticks", words: "The classics.", when: .any, finds: [
            Find("stick", "A good stick", "Straight, solid, smells of squirrel."),
            Find("half_stick", "Half a stick", "The other half is still out there."),
            Find("wishbone", "A forked one", "Make a wish and hold an end each."),
            Find("log", "Technically a log", "It did not fit through the gate."),
            Find("best_stick", "The best stick", "Every dog in the park has asked about it."),
            Find("driftwood", "Driftwood", "There is no ocean near here.", rare: true),
        ]),
        FindSet(id: "toys", name: "Toys", words: "Nobody saw anything.", when: .any, finds: [
            Find("tennis_ball", "Somebody's ball", "Finders keepers is the law here."),
            Find("rope", "A tug rope", "Both ends belong to me."),
            Find("frisbee", "A chewed frisbee", "More of a suggestion of a frisbee."),
            Find("duck", "A squeaky duck", "The squeak lasted four minutes."),
            Find("half_ball", "Half a ball", "Still works. Bounces sideways."),
            Find("golden_ball", "The golden ball", "Never thrown. Only admired.", rare: true),
        ]),
        FindSet(id: "trees", name: "From the trees", words: "Straight off the ground.", when: .any, finds: [
            Find("oak_leaf", "An oak leaf", "It was falling. Now it is caught."),
            Find("pinecone", "A pinecone", "Prickly. Worth it."),
            Find("feather", "A feather", "The pigeon was not consulted."),
            Find("maple_leaf", "A red one", "The best of about nine thousand."),
            Find("spinner", "A spinner", "Dropped it forty times. Still good."),
            Find("clover", "Four leaves", "Rolled on it for luck.", rare: true),
        ]),
        FindSet(id: "lost", name: "Lost things", words: "Turned in. To me.", when: .any, finds: [
            Find("sock", "One sock", "There is never a second one."),
            Find("mitten", "A lost mitten", "Someone has one cold hand."),
            Find("sun_hat", "Somebody's hat", "It blew. I ran. We are both fine."),
            Find("flip_flop", "A flip flop", "Left foot. Summer, probably."),
            Find("key", "A key", "It opens something. Not our door."),
            Find("bottle", "A message in a bottle", "It says: hello, dog.", rare: true),
        ]),
        FindSet(id: "dark", name: "After dark", words: "Only on evening walks.", when: .evening, finds: [
            Find("torch", "A flashlight", "Found it because it was on."),
            Find("glow_stick", "A glow stick", "Someone had a better night than us."),
            Find("owl_feather", "An owl's feather", "She heard me coming. Obviously."),
            Find("moon_stone", "A moon stone", "Warm on one side. No idea why."),
            Find("fireflies", "A jar of fireflies", "They let themselves out."),
            Find("fallen_star", "A fallen star", "Still a bit warm. Put it down gently.", rare: true),
        ]),
        FindSet(id: "cold", name: "Cold days", words: "Only in winter.", when: .winter, finds: [
            Find("snowball", "A snowball", "It was bigger when I found it."),
            Find("carrot", "A carrot nose", "The snowman was finished with it."),
            Find("bauble", "An ornament", "The tree has others."),
            Find("bell", "A jingle bell", "Everyone knows where I am now."),
            Find("scarf", "A long scarf", "I am wearing it home."),
            Find("snowflake", "One snowflake", "It hasn't melted. Don't ask.", rare: true),
        ]),
    ]

    public static let all: [Find] = sets.flatMap(\.finds)
    private static let byID = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
    public static func named(_ id: String) -> Find? { byID[id] }
    public static func set(of id: String) -> FindSet? { sets.first { $0.finds.contains { $0.id == id } } }

    /// Picks what turns up. Mostly something new while there is something new to find, and
    /// something rare about one walk in fourteen, never more than ten walks apart.
    static func pick(have: Set<String>, evening: Bool, winter: Bool, sinceRare: Int, using dice: inout some RandomNumberGenerator) -> Find {
        let isRare = sinceRare >= 9 || Int.random(in: 0..<14, using: &dice) == 0
        var pool: [Find] = []
        for set in sets where set.isOut(evening: evening, winter: winter) {
            let finds = set.finds.filter { $0.isRare == isRare }
            // Things you can only find now are twice as easy to find now.
            pool += set.when == .any ? finds : finds + finds
        }
        let fresh = pool.filter { !have.contains($0.id) }
        let wantsNew = Int.random(in: 0..<4, using: &dice) > 0
        return (fresh.isEmpty || !wantsNew ? pool : fresh).randomElement(using: &dice) ?? all[0]
    }
}

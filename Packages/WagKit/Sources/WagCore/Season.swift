import Foundation

/// What the park looks like, and what might be lying around in it. Worked out from the date and
/// the phone's own region, so it never needs to know where anyone is.
public enum Season: String, CaseIterable, Sendable {
    case spring, summer, autumn, winter

    public init(_ date: Date, region: String? = Locale.current.region?.identifier, calendar: Calendar = .current) {
        let month = calendar.component(.month, from: date)
        let quarter = (month % 12) / 3
        let isSouth = region.map(Self.southern.contains) ?? false
        let year: [Season] = [.winter, .spring, .summer, .autumn]
        self = year[(quarter + (isSouth ? 2 : 0)) % 4]
    }

    static let southern: Set<String> = [
        "AO", "AR", "AU", "BO", "BR", "BW", "CK", "CL", "FJ", "FK", "LS", "MG", "MU", "MW", "MZ", "NA", "NC", "NZ",
        "PE", "PF", "PG", "PY", "RE", "SB", "SZ", "TO", "UY", "VU", "WS", "ZA", "ZM", "ZW",
    ]
}

extension Calendar {
    /// The hours when the after dark things turn up.
    func isEvening(_ date: Date) -> Bool {
        let hour = component(.hour, from: date)
        return hour >= 17 || hour < 5
    }
}

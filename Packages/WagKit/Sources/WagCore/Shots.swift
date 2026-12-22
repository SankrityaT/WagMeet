import Foundation

/// The month a dog's shots are good until, in the owner's own words. WagMeet never checks it and
/// never asks for papers, so everywhere it appears it has to say whose word it is.
public struct Shots: Hashable, Sendable {
    public let year: Int
    public let month: Int

    public init?(year: Int, month: Int) {
        guard (1...12).contains(month), (2000...2200).contains(year) else { return nil }
        self.year = year
        self.month = month
    }

    public init(until date: Date) {
        let parts = Self.calendar.dateComponents([.year, .month], from: date)
        year = parts.year ?? 2000
        month = parts.month ?? 1
    }

    private static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar
    }

    /// The first day of that month.
    public var begins: Date { Self.calendar.date(from: DateComponents(year: year, month: month, day: 1)) ?? .distantPast }

    /// Good to the very end of the month.
    public func areGood(_ now: Date) -> Bool {
        guard let after = Self.calendar.date(byAdding: .month, value: 1, to: begins) else { return false }
        return now < after
    }

    /// No shot lasts five years, and nobody means a date from long ago.
    func isBelievable(_ now: Date) -> Bool {
        let years = begins.timeIntervalSince(now) / (365.25 * 86_400)
        return (-10...5).contains(years)
    }

    /// The months worth offering, starting with this one.
    public static func choices(_ now: Date) -> [Shots] {
        (0...36).compactMap { calendar.date(byAdding: .month, value: $0, to: Shots(until: now).begins) }.map(Shots.init(until:))
    }
}

/// Travels as one small number, 202703, to keep the code on the screen easy to scan.
extension Shots: Codable {
    public init(from decoder: any Decoder) throws {
        let box = try decoder.singleValueContainer()
        let number = try box.decode(Int.self)
        guard let shots = Shots(year: number / 100, month: number % 100) else {
            throw DecodingError.dataCorruptedError(in: box, debugDescription: "Not a month")
        }
        self = shots
    }

    public func encode(to encoder: any Encoder) throws {
        var box = encoder.singleValueContainer()
        try box.encode(year * 100 + month)
    }
}

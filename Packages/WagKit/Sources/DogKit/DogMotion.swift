import Foundation

/// Where every moving part of a dog is at one instant. A pure function of time, the way
/// Yolkling does it: same time in, same pixels out, so a still is just a moment of the loop.
public struct DogMotion: Equatable, Sendable {
    public var bob = 0.0, tilt = 0.0, breath = 0.0
    /// 1 open, close to 0 shut.
    public var eyes = 1.0
    /// Degrees.
    public var tail = 0.0, ear = 0.0, flap = 0.0, stride = 0.0
    public var tongue = 1.0
    public var lift = 0.0

    public static let still = DogMotion()

    /// - Parameters:
    ///   - seed: gives each dog its own rhythm. A row of dogs blinking together looks like a machine.
    ///   - joy: how hard the tail goes, 0 to 1.
    public static func at(_ time: Double, seed: Int = 0, joy: Double = 0.6, trotting: Bool = false, calm: Bool = false) -> DogMotion {
        var m = DogMotion()
        let t = time + noise(seed, 1) * 40
        m.eyes = blink(t, seed)
        // Reduce Motion keeps the blink, which moves nothing across the screen, and drops the rest.
        guard !calm else { return m }
        let breathing = sin(t * 2 * .pi / 3.6)
        m.breath = breathing * 0.009
        m.bob = -1.2 * (1 + breathing)
        m.tilt = 1.2 * sin(t * 2 * .pi / 7.1)
        m.tail = (4 + 9 * joy) * sin(t * 2 * .pi / (1.25 - 0.65 * joy))
        m.ear = twitch(t, seed)
        m.flap = -2 * (1 + breathing)
        m.tongue = 1 + 0.09 * sin(t * 2 * .pi / 0.84)
        if trotting {
            let step = sin(time * 2 * .pi / 0.36)
            m.stride = 24 * step
            m.lift = -5 * abs(step)
            m.bob = -3 * abs(cos(time * 2 * .pi / 0.36))
            m.flap = -9 * abs(step)
        }
        return m
    }

    private static func blink(_ t: Double, _ seed: Int) -> Double {
        let beat = 4.2, slot = Int((t / beat).rounded(.down))
        var shut = 0.0
        for i in (slot - 1)...(slot + 1) {
            let start = Double(i) * beat + noise(i &* 31 &+ seed, 2) * 2.6
            let x = (t - start) / 0.17
            if x > 0, x < 1 { shut = max(shut, sin(.pi * x)) }
        }
        return 1 - 0.92 * shut
    }

    private static func twitch(_ t: Double, _ seed: Int) -> Double {
        let beat = 6.4, slot = Int((t / beat).rounded(.down))
        let x = (t - Double(slot) * beat - noise(slot &* 17 &+ seed, 3) * 4) / 0.5
        return x > 0 && x < 1 ? 9 * sin(3 * .pi * x) * (1 - x) : 0
    }

    /// Repeatable noise, 0 to 1.
    static func noise(_ i: Int, _ salt: UInt64) -> Double {
        var x = UInt64(bitPattern: Int64(i)) &+ salt &* 0x9E37_79B9_7F4A_7C15
        x = (x ^ (x >> 30)) &* 0xBF58_476D_1CE4_E5B9
        x = (x ^ (x >> 27)) &* 0x94D0_49BB_1331_11EB
        return Double((x ^ (x >> 31)) >> 11) / 9_007_199_254_740_992
    }
}

import CoreHaptics
import UIKit

/// Small feelings under the thumb. Each one means something, none are decoration.
final class Haptics {
    static let shared = Haptics()

    private var engine: CHHapticEngine?

    private init() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        engine = try? CHHapticEngine()
        engine?.isAutoShutdownEnabled = true
    }

    func tap() { play([(0, 0.55, 0.6)]) }
    func tick() { play([(0, 0.4, 0.9)]) }
    /// Two quick damp breaths and a pause: a nose at work.
    func sniff() { play([(0, 0.4, 0.15), (0.09, 0.5, 0.15), (0.3, 0.4, 0.15), (0.39, 0.55, 0.15)]) }
    /// A new tag dropping onto the collar.
    func jingle() { play([(0, 0.9, 0.5), (0.11, 0.6, 0.95), (0.18, 0.45, 1), (0.27, 0.3, 1)]) }
    /// Something dropped at your feet, and the two little bounces after.
    func drop() { play([(0, 1, 0.35), (0.26, 0.55, 0.45), (0.44, 0.3, 0.55)]) }
    func off() { play([(0, 0.8, 0.25), (0.08, 0.5, 0.3)]) }
    func no() { play([(0, 0.7, 0.2), (0.11, 0.5, 0.2)]) }

    private func play(_ taps: [(time: TimeInterval, strength: Float, sharpness: Float)]) {
        guard let engine else { return UIImpactFeedbackGenerator(style: .light).impactOccurred() }
        let events = taps.map {
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: $0.strength),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: $0.sharpness),
            ], relativeTime: $0.time)
        }
        do {
            try engine.start()
            try engine.makePlayer(with: CHHapticPattern(events: events, parameters: [])).start(atTime: 0)
        } catch {}
    }
}

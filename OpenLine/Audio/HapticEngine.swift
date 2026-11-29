import Foundation

#if canImport(CoreHaptics)
import CoreHaptics
#endif
#if canImport(UIKit)
import UIKit
#endif

@MainActor
final class HapticEngine {
    var isMuted: Bool = false

    #if canImport(CoreHaptics)
    private var engine: CHHapticEngine?
    #endif

    init() {
        #if canImport(CoreHaptics)
        if CHHapticEngine.capabilitiesForHardware().supportsHaptics {
            engine = try? CHHapticEngine()
            engine?.isAutoShutdownEnabled = true
            engine?.resetHandler = { [weak self] in
                Task { @MainActor in
                    try? self?.engine?.start()
                }
            }
            try? engine?.start()
        }
        #endif
    }

    func triggerChoiceTap() {
        guard !isMuted else { return }
        #if canImport(CoreHaptics)
        if playPattern([
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.72),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.68),
                ],
                relativeTime: 0
            ),
        ]) { return }
        #endif
        #if canImport(UIKit)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        #endif
    }

    func triggerIncomingMessage(theme: StoryThemeID = .warmRose) {
        guard !isMuted else { return }
        #if canImport(CoreHaptics)
        let intensity: Float = theme == .warmRose ? 0.50 : 0.62
        let sharpness: Float = theme == .warmRose ? 0.25 : 0.75
        if playPattern([
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness),
                ],
                relativeTime: 0
            ),
        ]) { return }
        #endif
        #if canImport(UIKit)
        UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: 0.6)
        #endif
    }

    func triggerSubtleReceive() {
        triggerIncomingMessage(theme: .warmRose)
    }

    func selectionTick() {
        guard !isMuted else { return }
        #if canImport(UIKit)
        UISelectionFeedbackGenerator().selectionChanged()
        #endif
    }

    func triggerHeartbeatPulse() {
        guard !isMuted else { return }
        #if canImport(CoreHaptics)
        if playPattern([
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.86),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.22),
                ],
                relativeTime: 0
            ),
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.62),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.18),
                ],
                relativeTime: 0.15
            ),
        ]) { return }
        #endif
        #if canImport(UIKit)
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        #endif
    }

    func triggerWarning() {
        guard !isMuted else { return }
        #if canImport(CoreHaptics)
        if playPattern([
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.80),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.90),
                ],
                relativeTime: 0
            ),
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.65),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.95),
                ],
                relativeTime: 0.07
            ),
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.85),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.85),
                ],
                relativeTime: 0.14
            ),
        ]) { return }
        #endif
        #if canImport(UIKit)
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
        #endif
    }

    func triggerSkipWait() {
        guard !isMuted else { return }
        #if canImport(CoreHaptics)
        if playPattern([
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.45),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.45),
                ],
                relativeTime: 0
            ),
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.65),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.68),
                ],
                relativeTime: 0.05
            ),
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.85),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.85),
                ],
                relativeTime: 0.10
            ),
        ]) { return }
        #endif
        #if canImport(UIKit)
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
        #endif
    }

    func triggerEnding(isNegative: Bool) {
        guard !isMuted else { return }
        #if canImport(CoreHaptics)
        let events: [CHHapticEvent]
        if isNegative {
            events = [
                CHHapticEvent(
                    eventType: .hapticContinuous,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.65),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.20),
                    ],
                    relativeTime: 0,
                    duration: 0.28
                ),
            ]
        } else {
            events = [
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.60),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.45),
                    ],
                    relativeTime: 0
                ),
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.85),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.65),
                    ],
                    relativeTime: 0.12
                ),
            ]
        }
        if playPattern(events) { return }
        #endif
        #if canImport(UIKit)
        UINotificationFeedbackGenerator().notificationOccurred(isNegative ? .error : .success)
        #endif
    }

    #if canImport(CoreHaptics)
    private func playPattern(_ events: [CHHapticEvent]) -> Bool {
        guard let engine else { return false }
        do {
            try engine.start()
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
            return true
        } catch {
            return false
        }
    }
    #endif
}

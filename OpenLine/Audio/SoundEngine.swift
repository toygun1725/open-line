import AVFoundation
import Foundation

enum AmbienceProfile: Equatable, Hashable {
    case none
    case nightMenu
    case warmCafe
    case warmPub
    case iceBlizzard(critical: Bool)
}

@MainActor
final class SoundEngine {
    var isMuted: Bool = false
    var isAmbienceMuted: Bool = false {
        didSet { refreshAmbiencePlayback() }
    }

    private var playerPools: [String: [AVAudioPlayer]] = [:]
    private var lastIncomingByTheme: [StoryThemeID: String] = [:]
    private var ambiencePlayers: [AmbienceProfile: AVAudioPlayer] = [:]
    private var activeAmbienceProfile: AmbienceProfile = .none
    private var isAppActive: Bool = true
    private var silenceObserver: NSObjectProtocol?

    init() {
        configureAudioSession()
        preload(names: [
            "click1", "click2", "switch2", "rollover1",
            "drop_002", "drop_003", "glass_004", "pluck_001",
            "select_002", "select_004", "tick_001", "switch_002",
            "glitch_001", "glitch_003", "error_004", "maximize_006",
            "confirmation_002", "minimize_006",
        ])
        #if os(iOS)
        silenceObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.silenceSecondaryAudioHintNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.refreshAmbiencePlayback()
            }
        }
        #endif
    }

    deinit {
        if let silenceObserver {
            NotificationCenter.default.removeObserver(silenceObserver)
        }
    }

    func playClick() {
        play(name: "click2", volume: 0.40)
    }

    func playSwitch() {
        play(name: "switch2", volume: 0.48)
    }

    func playIncomingMessage(theme: StoryThemeID = .warmRose, glitchLevel: Int = 0) {
        let candidates: [String]
        let volume: Float
        switch theme {
        case .warmRose:
            candidates = ["drop_002", "drop_003", "glass_004"]
            volume = 0.42
        case .iceBlue:
            candidates = ["select_002", "select_004", "tick_001"]
            volume = 0.40
        }
        let available = candidates.filter { playerPools[$0] != nil }
        let poolNames = available.isEmpty ? ["click1", "rollover1"] : available
        let previous = lastIncomingByTheme[theme]
        let filtered = poolNames.count > 1 ? poolNames.filter { $0 != previous } : poolNames
        if let chosen = filtered.randomElement() {
            lastIncomingByTheme[theme] = chosen
            play(name: chosen, volume: volume)
        }
        if glitchLevel >= 2 {
            let glitchName = Bool.random() ? "glitch_001" : "glitch_003"
            play(name: glitchName, volume: 0.30)
        }
    }

    func playOutgoingReply(theme: StoryThemeID) {
        let preferred = theme == .warmRose ? "pluck_001" : "switch_002"
        play(name: playerPools[preferred] != nil ? preferred : "switch2", volume: 0.45)
    }

    func playSkipWait() {
        play(name: playerPools["maximize_006"] != nil ? "maximize_006" : "switch2", volume: 0.45)
    }

    func playSystemAlert(severity: StoryItem.SystemItem.Severity) {
        switch severity {
        case .critical:
            play(name: "error_004", volume: 0.42)
        case .warning:
            play(name: "glitch_001", volume: 0.26)
        case .success:
            play(name: "confirmation_002", volume: 0.34)
        case .info:
            break
        }
    }

    func playActUnlocked() {
        play(name: playerPools["confirmation_002"] != nil ? "confirmation_002" : "switch2", volume: 0.45)
    }

    func playEnding(isNegative: Bool) {
        let name = isNegative ? "minimize_006" : "confirmation_002"
        play(name: playerPools[name] != nil ? name : "switch2", volume: 0.50)
    }

    func updateAmbience(_ profile: AmbienceProfile, isActive: Bool = true) {
        let profileChanged = activeAmbienceProfile != profile
        let activeChanged = isAppActive != isActive
        activeAmbienceProfile = profile
        isAppActive = isActive
        if profileChanged || activeChanged {
            refreshAmbiencePlayback()
        }
    }

    private func refreshAmbiencePlayback() {
        let externalAudioPlaying: Bool
        #if os(iOS)
        externalAudioPlaying = AVAudioSession.sharedInstance().secondaryAudioShouldBeSilencedHint
        #else
        externalAudioPlaying = false
        #endif

        let shouldPlay = isAppActive && !isAmbienceMuted && !externalAudioPlaying && activeAmbienceProfile != .none
        for (profile, player) in ambiencePlayers where !shouldPlay || profile != activeAmbienceProfile {
            if player.isPlaying {
                player.setVolume(0, fadeDuration: 0.3)
            }
        }

        guard shouldPlay else { return }
        let player = ambiencePlayer(for: activeAmbienceProfile)
        guard let player else { return }
        let targetVol: Float = switch activeAmbienceProfile {
        case .none: 0
        case .nightMenu: 0.075
        case .warmCafe: 0.065
        case .warmPub: 0.080
        case .iceBlizzard(let critical): critical ? 0.11 : 0.085
        }
        if !player.isPlaying {
            player.volume = 0
            player.play()
        }
        player.setVolume(targetVol, fadeDuration: 0.45)
    }

    private func ambiencePlayer(for profile: AmbienceProfile) -> AVAudioPlayer? {
        if let existing = ambiencePlayers[profile] { return existing }
        guard profile != .none else { return nil }
        let wavData = Self.synthesizeSeamlessAmbienceWAV(profile: profile)
        guard let player = try? AVAudioPlayer(data: wavData) else { return nil }
        player.numberOfLoops = -1
        player.prepareToPlay()
        ambiencePlayers[profile] = player
        return player
    }

    private func configureAudioSession() {
        #if os(iOS)
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        #endif
    }

    private func preload(names: [String]) {
        for name in names {
            guard let url = Bundle.main.url(forResource: name, withExtension: "wav")
                ?? Bundle.main.url(forResource: name, withExtension: "wav", subdirectory: "Sounds") else {
                continue
            }
            var pool: [AVAudioPlayer] = []
            for _ in 0..<2 {
                if let player = try? AVAudioPlayer(contentsOf: url) {
                    player.enableRate = true
                    player.prepareToPlay()
                    pool.append(player)
                }
            }
            if !pool.isEmpty {
                playerPools[name] = pool
            }
        }
    }

    private func play(name: String, volume: Float) {
        guard !isMuted, let pool = playerPools[name], !pool.isEmpty else { return }
        let player = pool.first(where: { !$0.isPlaying }) ?? pool[0]
        player.currentTime = 0
        player.rate = Float.random(in: 0.96...1.04)
        player.volume = min(1.0, volume * Float.random(in: 0.93...1.05))
        player.play()
    }

    /// Generates an 8.0s seamless periodic 16kHz 16-bit mono PCM WAV in memory.
    private static func synthesizeSeamlessAmbienceWAV(profile: AmbienceProfile) -> Data {
        let sampleRate = 16_000
        let duration = 8.0
        let count = Int(Double(sampleRate) * duration)
        var seed: UInt64 = 0x9E37_79B9_7F4A_7C15
        var rawNoise = [Double](repeating: 0, count: count)
        for i in 0..<count {
            seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            let norm = Double((seed >> 33) & 0x7FFF_FFFF) / Double(0x7FFF_FFFF)
            rawNoise[i] = norm * 2.0 - 1.0
        }

        let windowRadius: Int
        let droneFreqA: Double
        let droneFreqB: Double
        let droneGain: Double
        let lfoCycles: Double
        switch profile {
        case .none:
            return Data()
        case .nightMenu:
            windowRadius = 26
            droneFreqA = 110.0
            droneFreqB = 165.0
            droneGain = 0.08
            lfoCycles = 1.0
        case .warmCafe:
            windowRadius = 32
            droneFreqA = 146.5
            droneFreqB = 220.0
            droneGain = 0.07
            lfoCycles = 2.0
        case .warmPub:
            windowRadius = 20
            droneFreqA = 130.5
            droneFreqB = 196.0
            droneGain = 0.09
            lfoCycles = 2.0
        case .iceBlizzard(let critical):
            windowRadius = critical ? 7 : 12
            droneFreqA = 528.0
            droneFreqB = 264.0
            droneGain = critical ? 0.065 : 0.045
            lfoCycles = critical ? 3.0 : 2.0
        }

        // Circular moving-average low-pass keeps sample[0] continuous with sample[count - 1].
        var prefix = [Double](repeating: 0, count: count + 1)
        for i in 0..<count {
            prefix[i + 1] = prefix[i] + rawNoise[i]
        }
        let span = Double(windowRadius * 2 + 1)
        var samples = [Int16](repeating: 0, count: count)
        for i in 0..<count {
            let start = i - windowRadius
            let end = i + windowRadius + 1
            let sum: Double
            if start >= 0 && end <= count {
                sum = prefix[end] - prefix[start]
            } else if start < 0 {
                sum = (prefix[count] - prefix[count + start]) + prefix[end]
            } else {
                sum = (prefix[count] - prefix[start]) + prefix[end - count]
            }
            let filteredNoise = (sum / span) * 2.2
            let t = Double(i) / Double(sampleRate)
            let lfo = 0.72 + 0.28 * sin(2.0 * .pi * lfoCycles * t / duration)
            let drone = sin(2.0 * .pi * droneFreqA * t) * 0.6 + sin(2.0 * .pi * droneFreqB * t) * 0.4
            let mixed = max(-0.98, min(0.98, filteredNoise * lfo + drone * droneGain))
            samples[i] = Int16(mixed * 32_767.0)
        }

        return encodeMonoWAV(samples: samples, sampleRate: sampleRate)
    }

    private static func encodeMonoWAV(samples: [Int16], sampleRate: Int) -> Data {
        let dataSize = UInt32(samples.count * 2)
        let chunkSize = UInt32(36) + dataSize
        var data = Data(capacity: 44 + Int(dataSize))
        func appendLE<T: FixedWidthInteger>(_ val: T) {
            var le = val.littleEndian
            withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
        }
        data.append(contentsOf: "RIFF".utf8)
        appendLE(chunkSize)
        data.append(contentsOf: "WAVE".utf8)
        data.append(contentsOf: "fmt ".utf8)
        appendLE(UInt32(16))
        appendLE(UInt16(1))
        appendLE(UInt16(1))
        appendLE(UInt32(sampleRate))
        appendLE(UInt32(sampleRate * 2))
        appendLE(UInt16(2))
        appendLE(UInt16(16))
        data.append(contentsOf: "data".utf8)
        appendLE(dataSize)
        for sample in samples {
            appendLE(sample)
        }
        return data
    }
}

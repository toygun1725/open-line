import AVFoundation
import Foundation

@MainActor
final class SoundEngine {
    var isMuted: Bool = false

    private var playerPools: [String: [AVAudioPlayer]] = [:]
    private var lastIncomingByTheme: [StoryThemeID: String] = [:]

    init() {
        configureAudioSession()
        preload(names: [
            "click1", "click2", "switch2", "rollover1",
            "drop_002", "drop_003", "glass_004", "pluck_001",
            "select_002", "select_004", "tick_001", "switch_002",
            "glitch_001", "glitch_003", "error_004", "maximize_006", "maximize_008",
            "confirmation_002", "minimize_006", "minimize_008",
        ])
    }

    func playClick() {
        play(name: "click2", volume: 0.40)
    }

    func playSwitch() {
        play(name: "switch2", volume: 0.48)
    }

    func playChatEnter() {
        play(name: playerPools["maximize_008"] != nil ? "maximize_008" : "switch2", volume: 0.44)
    }

    func playChatExit() {
        play(name: playerPools["minimize_008"] != nil ? "minimize_008" : "switch2", volume: 0.44)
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
}

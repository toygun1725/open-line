import Foundation
import Observation

enum RewardResult: Equatable { case earned, cancelled, unavailable }

@MainActor
@Observable
final class PlayerProfile {
    let catalog: StoryCatalog
    let monetization: MonetizationManager
    let reward: @MainActor () async -> RewardResult
    let sound: SoundEngine?
    let haptics: HapticEngine?
    private let store: SaveStore
    var language: AppLanguage { didSet { persist() } }
    var fontStyle: AppFontStyle { didSet { persist() } }
    var replyFontStyle: ReplyFontStyle { didSet { persist() } }
    var chatTextSize: ChatTextSize { didSet { persist() } }
    var isMuted: Bool { didSet { sound?.isMuted = isMuted; persist() } }
    var isHapticsMuted: Bool { didSet { haptics?.isMuted = isHapticsMuted; persist() } }
    var wallpaper: HomeWallpaper { didSet { persist() } }
    private(set) var unlockedWallpapers: Set<HomeWallpaper>
    private(set) var mutedStoryIDs: Set<String>
    private(set) var isAllAccessUnlocked: Bool
    var showPaywallSheet = false
    var isWatchingWallpaperAd = false
    var wallpaperAdFailed = false

    init(catalog: StoryCatalog, store: SaveStore, monetization: MonetizationManager,
         sound: SoundEngine?, haptics: HapticEngine?, reward: @escaping @MainActor () async -> RewardResult) {
        self.catalog = catalog
        self.store = store
        self.monetization = monetization
        self.sound = sound
        self.haptics = haptics
        self.reward = reward
        let saved = store.loadPreferences()
        language = saved?.language ?? (Locale.current.language.languageCode?.identifier == "en" ? .en : .tr)
        fontStyle = saved?.fontStyle ?? .automatic
        replyFontStyle = saved?.replyFontStyle ?? .plusJakarta
        chatTextSize = saved?.chatTextSize ?? .normal
        isMuted = saved?.isMuted ?? false
        isHapticsMuted = saved?.isHapticsMuted ?? false
        let loadedWallpaper = saved?.wallpaper ?? .openLine
        var unlockedSet = Set(saved?.unlockedWallpapers ?? [])
        if loadedWallpaper == .adalar { unlockedSet.insert(.adalar) }
        unlockedWallpapers = unlockedSet
        wallpaper = loadedWallpaper
        mutedStoryIDs = Set(saved?.mutedStoryIDs ?? [])
        isAllAccessUnlocked = saved?.isAllAccessUnlocked ?? false
        sound?.isMuted = isMuted
        haptics?.isMuted = isHapticsMuted
    }

    func resolvedMessageFont(for theme: StoryThemeID) -> AppFontStyle {
        fontStyle == .automatic ? theme.defaultMessageFontStyle : fontStyle
    }

    func isStoryMuted(_ storyID: String) -> Bool {
        mutedStoryIDs.contains(storyID)
    }

    func toggleStoryMuted(_ storyID: String) {
        if mutedStoryIDs.contains(storyID) {
            mutedStoryIDs.remove(storyID)
        } else {
            mutedStoryIDs.insert(storyID)
        }
        persist()
    }

    func isWallpaperUnlocked(_ choice: HomeWallpaper) -> Bool {
        guard choice.isFree else { return isAllAccessUnlocked }
        if choice.requiresRewardedAd {
            return isAllAccessUnlocked || unlockedWallpapers.contains(choice)
        }
        return true
    }

    @discardableResult
    func selectWallpaper(_ choice: HomeWallpaper) -> Bool {
        guard isWallpaperUnlocked(choice) else {
            if !choice.isFree {
                showPaywallSheet = true
            }
            return false
        }
        wallpaper = choice
        return true
    }

    @discardableResult
    func unlockWallpaperWithAd(_ choice: HomeWallpaper) async -> Bool {
        guard choice.isFree, !isWatchingWallpaperAd else { return false }
        if isWallpaperUnlocked(choice) {
            wallpaper = choice
            return true
        }
        isWatchingWallpaperAd = true
        wallpaperAdFailed = false
        defer { isWatchingWallpaperAd = false }
        let result = await reward()
        switch result {
        case .earned:
            unlockedWallpapers.insert(choice)
            wallpaper = choice
            persist()
            return true
        case .cancelled:
            return false
        case .unavailable:
            wallpaperAdFailed = true
            return false
        }
    }

    func applyAllAccessUnlock() {
        isAllAccessUnlocked = true
        showPaywallSheet = false
        persist()
    }

    private func persist() {
        store.savePreferences(AppPreferences(activeStoryID: catalog.defaultStoryId, language: language,
            fontStyle: fontStyle, replyFontStyle: replyFontStyle, chatTextSize: chatTextSize, isMuted: isMuted,
            isAmbienceMuted: true, isHapticsMuted: isHapticsMuted,
            isAllAccessUnlocked: isAllAccessUnlocked, wallpaper: wallpaper,
            unlockedWallpapers: Array(unlockedWallpapers),
            mutedStoryIDs: Array(mutedStoryIDs).sorted()))
    }
}

@MainActor
@Observable
final class LineDirectory {
    let profile: PlayerProfile
    let lines: [StoryEngine]
    let notifications: NotificationCoordinator
    private(set) var conversation: StoryEngine?
    var expandedID: String?
    private var requestedAccessFor: String?

    init(loader: StoryLoader = StoryLoader(), store: SaveStore = SaveStore(),
         notifications: NotificationCoordinator = NotificationCoordinator(), devicesEnabled: Bool = true,
         reward: (@MainActor () async -> RewardResult)? = nil) throws {
        let catalog = try loader.loadCatalog()
        let commerce = MonetizationManager()
        let player = PlayerProfile(catalog: catalog, store: store, monetization: commerce,
            sound: devicesEnabled ? SoundEngine() : nil, haptics: devicesEnabled ? HapticEngine() : nil,
            reward: reward ?? { await commerce.watchRewardedAd() })
        profile = player
        self.notifications = notifications
        let activities = devicesEnabled ? LiveActivityManager() : nil
        lines = try catalog.stories.map { entry in
            StoryEngine(entry: entry, story: try loader.loadStory(folder: entry.folder),
                profile: player, store: store, activities: activities, ticking: devicesEnabled)
        }
        for line in lines {
            line.onScheduleChange = { [weak self] in self?.scheduleNotifications() }
        }
    }

    func open(_ line: StoryEngine) {
        guard line.activeStory.isFree || profile.isAllAccessUnlocked else {
            requestedAccessFor = line.activeStory.id
            profile.showPaywallSheet = true
            return
        }
        let alreadyOpen = conversation?.activeStory.id == line.activeStory.id
        let firstConnection = !lines.contains(where: { $0.hasStarted })
        line.connect()
        conversation = line
        expandedID = nil
        if !alreadyOpen {
            profile.sound?.playChatEnter()
        }
        if firstConnection {
            notifications.requestAuthorizationIfNeeded { [weak self] in self?.scheduleNotifications() }
        }
    }

    func home(playSound: Bool = true) {
        let hadConversation = conversation != nil
        conversation = nil
        expandedID = nil
        if playSound && hadConversation {
            profile.sound?.playChatExit()
        }
    }

    func route(storyID: String, sessionID: String) {
        guard let line = lines.first(where: { $0.activeStory.id == storyID && $0.hasStarted }),
              line.sessionID == sessionID else { home(playSound: false); return }
        open(line)
    }

    func finishPaywall() {
        defer { requestedAccessFor = nil }
        if profile.isAllAccessUnlocked {
            sync()
            if let line = lines.first(where: { $0.activeStory.id == requestedAccessFor }) { open(line) }
        }
    }

    func sync(now: Date = Date()) { for line in lines { line.syncClock(now: now) } }

    func prepareForBackground() {
        for line in lines where line.hasStarted { line.prepareForBackground() }
        scheduleNotifications()
        home(playSound: false)
    }

    func toggleMute(for line: StoryEngine) {
        profile.toggleStoryMuted(line.activeStory.id)
        scheduleNotifications()
        profile.haptics?.selectionTick()
    }

    func reset(_ line: StoryEngine) {
        if conversation?.activeStory.id == line.activeStory.id {
            conversation = nil
        }
        line.resetLine()
        expandedID = nil
        profile.haptics?.selectionTick()
    }

    func scheduleNotifications(now: Date = Date()) {
        let plans = lines.filter { $0.hasStarted && !profile.isStoryMuted($0.activeStory.id) }.map { line in
            NotificationCoordinator.buildPlan(from: line.timeline, language: profile.language,
                senderName: line.activeStory.senderName.text(for: profile.language), now: now,
                storyID: line.activeStory.id, sessionID: line.sessionID,
                theme: line.activeStory.theme)
        }
        notifications.schedule(plans, now: now, isMuted: profile.isMuted)
    }
}

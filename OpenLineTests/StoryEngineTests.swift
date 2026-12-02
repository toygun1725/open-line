import SwiftUI
import XCTest
@testable import OpenLine

@MainActor
final class StoryEngineTests: XCTestCase {
    private func tempDirectory() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("OpenLineTests_\(UUID())")
    }

    private func directory(_ root: URL, reward: @escaping @MainActor () async -> RewardResult = { .unavailable }) throws -> LineDirectory {
        try LineDirectory(loader: StoryLoader(bundle: Bundle(for: StoryEngine.self)),
            store: SaveStore(directoryURL: root), notifications: NotificationCoordinator(center: nil),
            devicesEnabled: false, reward: reward)
    }

    func testInboxDoesNotStartClocksAndDecisionsArePermanent() async throws {
        let root = tempDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let hub = try directory(root)
        let table = hub.lines[0], upcoming = hub.lines[1]
        hub.expandedID = table.activeStory.id
        XCTAssertTrue(hub.lines.allSatisfy { !$0.hasStarted })
        XCTAssertTrue(upcoming.activeStory.isComingSoon)
        hub.open(upcoming)
        XCTAssertEqual(hub.comingSoonAlertStory?.id, upcoming.activeStory.id)
        XCTAssertFalse(hub.profile.showPaywallSheet)
        XCTAssertFalse(upcoming.hasStarted)
        hub.comingSoonAlertStory = nil
        hub.open(table)
        let choice = try XCTUnwrap(table.timeline.last)
        table.selectChoice(eventID: choice.id, optionIndex: 1, now: choice.fireDate)
        let recorded = table.timeline
        table.selectChoice(eventID: choice.id, optionIndex: 0, now: choice.fireDate)
        await table.replay(eventID: choice.id)
        XCTAssertEqual(table.timeline, recorded)
        hub.home()
        let restored = try directory(root)
        XCTAssertNil(restored.conversation)
        XCTAssertEqual(restored.lines[0].sessionID, table.sessionID)
        XCTAssertEqual(restored.lines[0].timeline.first(where: { $0.id == choice.id })?.chosenOptionIndex, 1)
        XCTAssertFalse(restored.lines[1].hasStarted)
        hub.profile.applyAllAccessUnlock()
        hub.open(upcoming)
        XCTAssertFalse(upcoming.hasStarted)
        XCTAssertEqual(hub.comingSoonAlertStory?.id, upcoming.activeStory.id)
        hub.route(storyID: table.activeStory.id, sessionID: table.sessionID)
        XCTAssertTrue(hub.conversation === table)
        hub.route(storyID: table.activeStory.id, sessionID: "expired")
        XCTAssertNil(hub.conversation)
        XCTAssertEqual(table.timeline, recorded)
    }

    func testReadPositionPersistsOnlyDeliveredMessagesAndNeverMovesBack() throws {
        let root = tempDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let table = try directory(root).lines[0]
        table.connect()
        let messages = table.timeline.indices.filter {
            if case .message = table.timeline[$0].kind { return true }
            return false
        }
        let first = try XCTUnwrap(messages.first)
        let last = try XCTUnwrap(messages.last)
        table.markRead(through: last)
        XCTAssertEqual(table.lastReadMessageIndex, -1)
        table.syncClock(now: table.timeline[last].fireDate)
        table.markRead(through: last)
        table.markRead(through: first)
        let restored = try directory(root)
        XCTAssertEqual(restored.lines[0].lastReadMessageIndex, last)
        XCTAssertNil(restored.lines[1].lastReadMessageIndex)
    }

    private func seedEnding(_ root: URL, at date: Date) -> UUID {
        let text = LocalizedText(tr: "Son", en: "End")
        let event = ScheduledEvent(id: UUID(), nodeID: "act3_thursday_coffee", act: 3, fireDate: date,
            kind: .ending(endingId: "second_date", title: text, summary: text), stateSnapshot: [:], chosenOptionIndex: nil)
        let saved = PersistedSaveState(activeStoryID: "masa_7", storyVersion: "5.0.0", timeline: [event], variables: [:],
            language: .tr, fontStyle: .editorial, isFastModeUnlocked: true, isFastModeEnabled: true,
            isMuted: false, unlockedEndings: ["just_friends"], sessionID: "original")
        SaveStore(directoryURL: root).save(saved, storyID: "masa_7")
        return event.id
    }

    func testReplayRequiresVisibleEndingAndOneEarnedReward() async throws {
        let root = tempDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let future = Date().addingTimeInterval(60)
        let eventID = seedEnding(root, at: future)
        var result = RewardResult.cancelled
        var requests = 0
        let hub = try directory(root) {
            requests += 1
            await Task.yield()
            return result
        }
        let table = hub.lines[0]
        await table.replay(eventID: eventID)
        XCTAssertEqual(requests, 0)
        table.syncClock(now: future.addingTimeInterval(1))
        await table.replay(eventID: eventID)
        XCTAssertEqual(table.sessionID, "original")
        result = .unavailable
        await table.replay(eventID: eventID)
        XCTAssertTrue(table.adFailed)
        XCTAssertNotNil(table.visibleEnding)
        result = .earned
        async let first: Void = table.replay(eventID: eventID)
        async let second: Void = table.replay(eventID: eventID)
        _ = await (first, second)
        XCTAssertEqual(requests, 3)
        XCTAssertNotEqual(table.sessionID, "original")
        XCTAssertNil(table.visibleEnding)
        XCTAssertEqual(table.unlockedEndings, ["second_date", "just_friends"])
        XCTAssertFalse(hub.lines[1].hasStarted)
    }

    func testFullAccessReplaysWithoutAdAndKeepsFullWaits() async throws {
        let root = tempDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let eventID = seedEnding(root, at: Date().addingTimeInterval(-60))
        let hub = try directory(root) { XCTFail("Paid replay requested an ad"); return .unavailable }
        hub.profile.applyAllAccessUnlock()
        let table = hub.lines[0]
        await table.replay(eventID: eventID)
        for _ in 0..<2 {
            let choice = try XCTUnwrap(table.timeline.last)
            table.selectChoice(eventID: choice.id, optionIndex: 0, now: choice.fireDate)
        }
        let wait = try XCTUnwrap(table.timeline.compactMap { event -> TimeInterval? in
            if case .delayStart(_, let start, let end) = event.kind { return end.timeIntervalSince(start) }
            return nil
        }.first)
        XCTAssertEqual(wait, 1800)
    }

    func testStoryVersionUpgradeResetsStaleTimelinePreservingUnlockedEndings() throws {
        let root = tempDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let staleEvent = ScheduledEvent(
            id: UUID(), nodeID: "act1_opening", act: 1, fireDate: Date(),
            kind: .message(text: LocalizedText(tr: "Eski mesaj", en: "Old message"), glitchLevel: 0, haptic: nil, integritySnapshot: 70),
            stateSnapshot: [:], chosenOptionIndex: nil
        )
        let oldSave = PersistedSaveState(
            activeStoryID: "masa_7", storyVersion: nil, timeline: [staleEvent], variables: [:],
            language: .tr, fontStyle: .editorial, isFastModeUnlocked: false, isFastModeEnabled: false,
            isMuted: false, unlockedEndings: ["just_friends"], sessionID: "legacy-session"
        )
        SaveStore(directoryURL: root).save(oldSave, storyID: "masa_7")

        let hub = try directory(root)
        let table = hub.lines[0]
        XCTAssertFalse(table.hasStarted)
        XCTAssertTrue(table.timeline.isEmpty)
        XCTAssertEqual(table.unlockedEndings, ["just_friends"])

        table.connect()
        XCTAssertTrue(table.hasStarted)
        table.resetLine()
        XCTAssertFalse(table.hasStarted)
        XCTAssertEqual(table.unlockedEndings, ["just_friends"])
    }

    func testSkipActiveWaitRequiresAllAccessAndAdvancesOnlyCurrentWait() throws {
        let root = tempDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let hub = try directory(root)
        let table = hub.lines[0]
        hub.open(table)
        for _ in 0..<2 {
            let choice = try XCTUnwrap(table.timeline.last)
            table.selectChoice(eventID: choice.id, optionIndex: 0, now: choice.fireDate)
        }
        let delayIdx = try XCTUnwrap(table.timeline.firstIndex {
            if case .delayStart = $0.kind { return true }
            return false
        })
        guard case .delayStart(_, let startDate, let endDate) = table.timeline[delayIdx].kind else {
            return XCTFail("Expected delayStart")
        }
        let skipMoment = startDate.addingTimeInterval(10)
        table.syncClock(now: skipMoment)
        XCTAssertFalse(table.skipActiveWait(now: skipMoment))
        XCTAssertNotNil(table.activeDelayEvent)
        XCTAssertTrue(endDate > skipMoment)

        hub.profile.applyAllAccessUnlock()
        XCTAssertTrue(table.skipActiveWait(now: skipMoment))
        XCTAssertNil(table.activeDelayEvent)

        let nextEvent = table.timeline[delayIdx + 1]
        XCTAssertTrue(nextEvent.fireDate > skipMoment)
        XCTAssertTrue(nextEvent.fireDate <= skipMoment.addingTimeInterval(10))

        table.syncClock(now: skipMoment.addingTimeInterval(5))
        let restored = try directory(root)
        restored.lines[0].syncClock(now: skipMoment.addingTimeInterval(5))
        XCTAssertNil(restored.lines[0].activeDelayEvent)
    }

    func testNotificationBudgetPreservesBothReturnsAndCoalescesWithinEachStory() {
        let now = Date()
        func plan(_ id: String) -> [PlannedNotification] {
            let events = (0..<72).map { index in
                ScheduledEvent(id: UUID(), nodeID: "n", act: 1,
                    fireDate: now.addingTimeInterval(index == 0 ? 1 : Double(index * 20 - 10)),
                    kind: .message(text: LocalizedText(tr: "\(index)", en: "\(index)"), glitchLevel: 0,
                    haptic: nil, integritySnapshot: 80), stateSnapshot: [:], chosenOptionIndex: nil)
            }
            return NotificationCoordinator.buildPlan(from: events, language: .tr, senderName: id,
                now: now, storyID: id, sessionID: "run")
        }
        let result = NotificationCoordinator.merge([plan("masa_7"), plan("kuzey_sirti")])
        XCTAssertEqual(result.count, 48)
        for id in ["masa_7", "kuzey_sirti"] {
            let items = result.filter { $0.storyID == id }
            XCTAssertEqual(items.first?.body, "1")
            XCTAssertEqual(items.last?.body, "71")
        }
    }

    func testThemeNotificationSoundsAndAudioPreferencesPersist() throws {
        let root = tempDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let now = Date()
        let event = ScheduledEvent(
            id: UUID(),
            nodeID: "n",
            act: 1,
            fireDate: now.addingTimeInterval(30),
            kind: .message(text: LocalizedText(tr: "Merhaba", en: "Hello"), glitchLevel: 0, haptic: "pulse", integritySnapshot: 80),
            stateSnapshot: [:],
            chosenOptionIndex: nil
        )
        let warmPlan = NotificationCoordinator.buildPlan(
            from: [event], language: .tr, senderName: "Atacan", now: now, storyID: "masa_7", sessionID: "s1", theme: .warmRose
        )
        let icePlan = NotificationCoordinator.buildPlan(
            from: [event], language: .tr, senderName: "Emre", now: now, storyID: "kuzey_sirti", sessionID: "s2", theme: .iceBlue
        )
        XCTAssertEqual(warmPlan.first?.soundName, "notif_warm_rose.wav")
        XCTAssertEqual(icePlan.first?.soundName, "notif_ice_blue.wav")

        let hub = try directory(root)
        hub.profile.isMuted = true
        hub.profile.isHapticsMuted = true
        let reloaded = try directory(root)
        XCTAssertTrue(reloaded.profile.isMuted)
        XCTAssertTrue(reloaded.profile.isHapticsMuted)
    }

    func testRewardedAdReducesActiveWaitOncePerDelay() async throws {
        let root = tempDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        var requests = 0
        let hub = try directory(root) {
            requests += 1
            return .earned
        }
        let table = hub.lines[0]
        hub.open(table)
        for _ in 0..<2 {
            let choice = try XCTUnwrap(table.timeline.last)
            table.selectChoice(eventID: choice.id, optionIndex: 0, now: choice.fireDate)
        }
        let delayIdx = try XCTUnwrap(table.timeline.firstIndex {
            if case .delayStart = $0.kind { return true }
            return false
        })
        guard case .delayStart(_, let startDate, let endDate) = table.timeline[delayIdx].kind else {
            return XCTFail("Expected delayStart")
        }
        table.syncClock(now: startDate.addingTimeInterval(5))
        XCTAssertNotNil(table.activeDelayEvent)
        let firstReduced = await table.watchAdToReduceWait(seconds: 900)
        XCTAssertTrue(firstReduced)
        XCTAssertEqual(requests, 1)
        XCTAssertTrue(table.didReduceActiveWaitByAd)
        if case .delayStart(_, _, let reducedEnd) = table.activeDelayEvent?.kind {
            XCTAssertLessThan(reducedEnd, endDate.addingTimeInterval(-800))
        } else {
            XCTFail("Expected active delay to remain with remaining reduced time")
        }

        let secondReduced = await table.watchAdToReduceWait(seconds: 900)
        XCTAssertFalse(secondReduced)
        XCTAssertEqual(requests, 1)
    }

    func testWallpaperSelectionPersistsAcrossReloads() async throws {
        let root = tempDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        var result = RewardResult.cancelled
        var requests = 0
        let hub = try directory(root) {
            requests += 1
            return result
        }
        XCTAssertEqual(hub.profile.wallpaper, .openLine)
        XCTAssertFalse(hub.profile.isWallpaperUnlocked(.adalar))
        XCTAssertFalse(hub.profile.selectWallpaper(.adalar))

        let cancelled = await hub.profile.unlockWallpaperWithAd(.adalar)
        XCTAssertFalse(cancelled)
        XCTAssertEqual(requests, 1)
        XCTAssertEqual(hub.profile.wallpaper, .openLine)

        result = .earned
        let earned = await hub.profile.unlockWallpaperWithAd(.adalar)
        XCTAssertTrue(earned)
        XCTAssertEqual(requests, 2)
        XCTAssertTrue(hub.profile.isWallpaperUnlocked(.adalar))
        XCTAssertEqual(hub.profile.wallpaper, .adalar)

        let reloaded = try directory(root)
        XCTAssertTrue(reloaded.profile.isWallpaperUnlocked(.adalar))
        XCTAssertEqual(reloaded.profile.wallpaper, .adalar)
        XCTAssertTrue(reloaded.profile.selectWallpaper(.openLine))
        XCTAssertTrue(reloaded.profile.selectWallpaper(.adalar))

        let rootPaid = tempDirectory()
        defer { try? FileManager.default.removeItem(at: rootPaid) }
        let paidHub = try directory(rootPaid) { XCTFail("Paid user should unlock Adalar without an ad"); return .unavailable }
        paidHub.profile.applyAllAccessUnlock()
        XCTAssertTrue(paidHub.profile.isWallpaperUnlocked(.adalar))
        XCTAssertTrue(paidHub.profile.selectWallpaper(.adalar))
    }

    func testNightPaletteActivatesDuringNightHours() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        let dayDate = DateComponents(calendar: calendar, timeZone: calendar.timeZone, year: 2026, month: 11, day: 29, hour: 14, minute: 0).date!
        let eveningDate = DateComponents(calendar: calendar, timeZone: calendar.timeZone, year: 2026, month: 11, day: 29, hour: 22, minute: 0).date!
        let preDawnDate = DateComponents(calendar: calendar, timeZone: calendar.timeZone, year: 2026, month: 11, day: 29, hour: 3, minute: 30).date!

        XCTAssertFalse(StoryPalette.isNightTime(date: dayDate, calendar: calendar))
        XCTAssertTrue(StoryPalette.isNightTime(date: eveningDate, calendar: calendar))
        XCTAssertTrue(StoryPalette.isNightTime(date: preDawnDate, calendar: calendar))

        let dayWarm = StoryPalette.palette(for: .warmRose, isNight: false)
        let nightWarm = StoryPalette.palette(for: .warmRose, isNight: true)
        XCTAssertNotEqual(dayWarm.plateTop, nightWarm.plateTop)
        XCTAssertNotEqual(dayWarm.wellBg, nightWarm.wellBg)
    }

    func testReplyFontAndChatTextSizeDefaultsAndPersistence() throws {
        let root = tempDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let hub = try directory(root)
        XCTAssertEqual(hub.profile.fontStyle, .automatic)
        XCTAssertEqual(hub.lines[0].fontStyle, .editorial)
        XCTAssertEqual(hub.lines[1].fontStyle, .plexMono)
        XCTAssertEqual(hub.profile.replyFontStyle, .plusJakarta)
        XCTAssertEqual(hub.profile.chatTextSize, .normal)
        XCTAssertEqual(hub.profile.chatTextSize.pointSize, 16)

        hub.profile.fontStyle = .manrope
        hub.profile.replyFontStyle = .manrope
        hub.profile.chatTextSize = .large

        let reloaded = try directory(root)
        XCTAssertEqual(reloaded.profile.fontStyle, .manrope)
        XCTAssertEqual(reloaded.lines[0].fontStyle, .manrope)
        XCTAssertEqual(reloaded.lines[1].fontStyle, .manrope)
        XCTAssertEqual(reloaded.profile.replyFontStyle, .manrope)
        XCTAssertEqual(reloaded.profile.chatTextSize, .large)
        XCTAssertEqual(reloaded.profile.chatTextSize.pointSize, 18)
    }

    func testStoryMutePersistenceAndReset() throws {
        let root = tempDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let hub = try directory(root)
        let line = hub.lines[0]
        let storyID = line.activeStory.id

        hub.open(line)
        XCTAssertTrue(line.hasStarted)
        XCTAssertFalse(hub.profile.isStoryMuted(storyID))

        hub.toggleMute(for: line)
        XCTAssertTrue(hub.profile.isStoryMuted(storyID))

        let reloaded = try directory(root)
        XCTAssertTrue(reloaded.profile.isStoryMuted(storyID))

        reloaded.toggleMute(for: reloaded.lines[0])
        XCTAssertFalse(reloaded.profile.isStoryMuted(storyID))

        reloaded.reset(reloaded.lines[0])
        XCTAssertFalse(reloaded.lines[0].hasStarted)
        XCTAssertTrue(reloaded.lines[0].timeline.isEmpty)
    }

    func testProgressiveStoryDiscoveryAndOrdering() throws {
        let root = tempDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let hub = try directory(root)

        XCTAssertEqual(hub.lines.count, 5)
        XCTAssertEqual(hub.visibleLines.map(\.activeStory.id), ["masa_7"])
        XCTAssertFalse(hub.profile.allStoriesRevealed)

        let table = hub.lines[0]
        hub.open(table)

        // First choice has no wait yet — still only Masa 7 visible.
        let firstChoice = try XCTUnwrap(table.timeline.last)
        table.selectChoice(eventID: firstChoice.id, optionIndex: 0, now: firstChoice.fireDate)
        let secondChoice = try XCTUnwrap(table.timeline.last)
        table.syncClock(now: secondChoice.fireDate)
        XCTAssertEqual(hub.visibleLines.map(\.activeStory.id), ["masa_7"])

        // Second choice leads into the 1st wait — reaching it while in chat reveals story #2 and shows banner/badge.
        table.selectChoice(eventID: secondChoice.id, optionIndex: 0, now: secondChoice.fireDate)
        let firstDelay = try XCTUnwrap(table.timeline.first {
            if case .delayStart = $0.kind { return true }
            return false
        })
        table.syncClock(now: firstDelay.fireDate)
        XCTAssertEqual(hub.visibleLines.map(\.activeStory.id), ["masa_7", "tercuman"])
        XCTAssertTrue(hub.hasUnseenDiscoveryBadge)
        XCTAssertEqual(hub.discoveryBannerStory?.id, "tercuman")

        // Returning home clears the in-chat badge and floating banner.
        hub.home(playSound: false)
        XCTAssertFalse(hub.hasUnseenDiscoveryBadge)
        XCTAssertNil(hub.discoveryBannerStory)

        let reloaded = try directory(root)
        XCTAssertEqual(reloaded.visibleLines.map(\.activeStory.id), ["masa_7", "tercuman"])

        // Resetting Masa 7 preserves already-discovered stories.
        reloaded.reset(reloaded.lines[0])
        XCTAssertEqual(reloaded.visibleLines.map(\.activeStory.id), ["masa_7", "tercuman"])

        // Purchasing All-Access immediately reveals every story even before finishing Masa 7.
        reloaded.profile.applyAllAccessUnlock()
        XCTAssertTrue(reloaded.profile.allStoriesRevealed)
        XCTAssertEqual(reloaded.visibleLines.count, reloaded.lines.count)

        // Notify-me interest persists across reloads.
        XCTAssertFalse(reloaded.profile.isInterestedInStory("tercuman"))
        reloaded.profile.toggleStoryInterest("tercuman")
        XCTAssertTrue(reloaded.profile.isInterestedInStory("tercuman"))
        let interestReloaded = try directory(root)
        XCTAssertTrue(interestReloaded.profile.isInterestedInStory("tercuman"))
        XCTAssertEqual(Set(interestReloaded.lines.map(\.activeStory.theme)).count, 5)

        // Completing Masa 7 as a free user also permanently reveals every story (including future additions).
        let endRoot = tempDirectory()
        defer { try? FileManager.default.removeItem(at: endRoot) }
        _ = seedEnding(endRoot, at: Date().addingTimeInterval(-60))
        let finishedHub = try directory(endRoot)
        XCTAssertTrue(finishedHub.profile.allStoriesRevealed)
        XCTAssertEqual(finishedHub.visibleLines.count, finishedHub.lines.count)
    }
}

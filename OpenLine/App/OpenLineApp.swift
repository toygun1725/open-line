import SwiftUI
import OSLog
import UIKit

@main
struct OpenLineApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @Environment(\.scenePhase) private var phase
    @State private var directory: LineDirectory?
    @State private var loadError: String?
    @State private var changingIcon = false

    var body: some Scene {
        WindowGroup {
            Group {
                if let directory {
                    OpenLineRoot(directory: directory)
                } else if let loadError {
                    ContentUnavailableView("Open Line", systemImage: "exclamationmark.triangle", description: Text(loadError))
                } else { ProgressView() }
            }
            .task {
                guard directory == nil, loadError == nil else { return }
                do {
                    let hub = try LineDirectory()
                    directory = hub
                    hub.syncAmbience(isActive: phase == .active)
                    followPendingLink()
                    let profile = hub.profile
                    if await profile.monetization.configure(productID: profile.catalog.iapProductId,
                        fallbackPrice: profile.catalog.iapPriceDisplay.text(for: profile.language)) {
                        profile.applyAllAccessUnlock()
                        hub.sync()
                    }
                } catch { loadError = error.localizedDescription }
            }
            .onOpenURL { OpenLineLink.shared.receive($0); followPendingLink() }
            .task(id: phase) {
                guard phase == .active else { return }
                await resetToPrimaryIconIfNeeded()
            }
            .onChange(of: OpenLineLink.shared.pending) { _, _ in followPendingLink() }
            .onChange(of: directory?.conversation?.activeStory.id) { _, id in
                OpenLineLink.shared.foregroundStory = id
                directory?.syncAmbience(isActive: phase == .active)
            }
            .onChange(of: directory?.conversation?.activeStageIndex) { _, _ in
                directory?.syncAmbience(isActive: phase == .active)
            }
            .onChange(of: directory?.conversation?.integrityPercent) { _, _ in
                directory?.syncAmbience(isActive: phase == .active)
            }
            .onChange(of: directory?.profile.language) { _, _ in directory?.sync(); directory?.scheduleNotifications() }
            .onChange(of: directory?.profile.isMuted) { _, _ in directory?.scheduleNotifications() }
            .onChange(of: phase) { _, newPhase in
                if newPhase == .background {
                    directory?.syncAmbience(isActive: false)
                    directory?.prepareForBackground()
                } else if newPhase == .active {
                    directory?.sync()
                    directory?.syncAmbience(isActive: true)
                    followPendingLink()
                }
            }
        }
    }

    @MainActor
    private func resetToPrimaryIconIfNeeded() async {
        let app = UIApplication.shared
        guard app.supportsAlternateIcons, app.alternateIconName != nil, !changingIcon else { return }
        changingIcon = true
        defer { changingIcon = false }
        do {
            try await app.setAlternateIconName(nil)
        } catch {
            Logger(subsystem: Bundle.main.bundleIdentifier ?? "OpenLine", category: "AppIcon")
                .error("Could not restore primary app icon: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func followPendingLink() {
        guard let directory, let link = OpenLineLink.shared.pending else { return }
        directory.route(storyID: link.story, sessionID: link.session)
        OpenLineLink.shared.pending = nil
    }
}

private struct OpenLineRoot: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let directory: LineDirectory
    @State private var settings = false
    @State private var pendingPaywall = false
    var body: some View {
        @Bindable var profile = directory.profile
        Group {
            if let line = directory.conversation {
                ChronoChassisView(engine: line, canRead: !settings && !profile.showPaywallSheet,
                                  onHome: directory.home, onSettings: { settings = true })
                    .id(line.activeStory.id)
                    .preferredColorScheme(.light)
                    .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.98)))
            } else {
                NightInboxView(directory: directory, onSettings: { settings = true })
                    .preferredColorScheme(.dark)
                    .transition(.opacity)
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.24), value: directory.conversation?.activeStory.id)
        .sheet(isPresented: $settings, onDismiss: {
            if pendingPaywall {
                pendingPaywall = false
                profile.showPaywallSheet = true
            }
        }) {
            let targetLine = directory.conversation ?? directory.lines.first(where: \.hasStarted)
            SettingsSheetView(
                profile: profile,
                activeLineTitle: targetLine?.activeStory.title.text(for: profile.language),
                onOpenPaywall: {
                    pendingPaywall = true
                    settings = false
                },
                onResetActiveLine: resetHandler(for: targetLine)
            )
        }
        .sheet(isPresented: $profile.showPaywallSheet, onDismiss: directory.finishPaywall) {
            AllAccessPaywallSheetView(profile: profile)
        }
    }

    @MainActor
    private func resetHandler(for line: StoryEngine?) -> (() -> Void)? {
        guard let line else { return nil }
        return {
            line.resetLine()
            directory.home()
            directory.scheduleNotifications()
        }
    }
}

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
            }
            .onChange(of: directory?.profile.language) { _, _ in directory?.sync(); directory?.scheduleNotifications() }
            .onChange(of: directory?.profile.isMuted) { _, _ in directory?.scheduleNotifications() }
            .onChange(of: phase) { _, newPhase in
                if newPhase == .background {
                    directory?.prepareForBackground()
                } else if newPhase == .active {
                    directory?.sync()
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

private struct DuoBlurModifier: ViewModifier {
    let blur: CGFloat
    let opacity: Double

    func body(content: Content) -> some View {
        content
            .blur(radius: blur)
            .opacity(opacity)
    }
}

private struct OpenLineRoot: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let directory: LineDirectory
    @State private var settings = false
    @State private var wallpapers = false
    @State private var lineInfo = false
    @State private var pendingPaywall = false
    @State private var swipeBackOffset: CGFloat = 0
    @State private var isSwipingBack = false
    var body: some View {
        @Bindable var profile = directory.profile
        let hasChat = directory.conversation != nil
        TimelineView(.everyMinute) { clock in
            let isNight = StoryPalette.isNightTime(date: clock.date)
            GeometryReader { geo in
                let width = max(1, geo.size.width)
                let swipeProgress = hasChat ? min(1, max(0, swipeBackOffset / (width * 0.62))) : 1
                ZStack {
                    NightInboxView(directory: directory, onSettings: { settings = true }, onWallpapers: { wallpapers = true })
                        .blur(radius: hasChat && !reduceMotion ? 20 * (1 - swipeProgress) : 0)
                        .overlay(
                            Color.black.opacity(hasChat ? 0.18 * (1 - swipeProgress) : 0)
                                .ignoresSafeArea()
                                .allowsHitTesting(false)
                        )
                        .allowsHitTesting(!hasChat)
                        .accessibilityHidden(hasChat)

                    if let line = directory.conversation {
                        ChronoChassisView(
                            engine: line,
                            canRead: !settings && !wallpapers && !lineInfo && !profile.showPaywallSheet && !isSwipingBack,
                            isNight: isNight,
                            hasNewLineBadge: directory.hasUnseenDiscoveryBadge,
                            onTapInfo: { lineInfo = true },
                            onHome: closeChat,
                            onSettings: { settings = true }
                        )
                        .id(line.activeStory.id)
                        .blur(radius: reduceMotion ? 0 : 18 * swipeProgress)
                        .opacity(1.0 - 0.92 * swipeProgress)
                        .transition(
                            reduceMotion
                                ? .opacity
                                : .modifier(
                                    active: DuoBlurModifier(blur: 20, opacity: 0),
                                    identity: DuoBlurModifier(blur: 0, opacity: 1)
                                )
                        )
                        .zIndex(1)
                        .simultaneousGesture(
                            DragGesture(minimumDistance: 14, coordinateSpace: .local)
                                .onChanged { value in
                                    if !isSwipingBack {
                                        guard value.startLocation.x <= 32,
                                              value.translation.width > 8,
                                              value.translation.width > abs(value.translation.height) * 1.15 else { return }
                                        isSwipingBack = true
                                    }
                                    swipeBackOffset = max(0, value.translation.width)
                                }
                                .onEnded { value in
                                    guard isSwipingBack else { return }
                                    isSwipingBack = false
                                    let shouldPop = value.translation.width > width * 0.30 || value.predictedEndTranslation.width > width * 0.52
                                    if shouldPop {
                                        closeChat()
                                    } else {
                                        withAnimation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.88)) {
                                            swipeBackOffset = 0
                                        }
                                    }
                                }
                        )
                    }

                    if hasChat, let bannerStory = directory.discoveryBannerStory {
                        VStack {
                            DiscoveryBannerView(
                                story: bannerStory,
                                language: profile.language,
                                onTap: {
                                    withAnimation(reduceMotion ? .easeOut(duration: 0.18) : .spring(response: 0.40, dampingFraction: 0.94)) {
                                        swipeBackOffset = 0
                                        directory.openDiscoveryBanner()
                                    }
                                },
                                onDismiss: {
                                    withAnimation(reduceMotion ? .easeOut(duration: 0.18) : .spring(response: 0.34, dampingFraction: 0.9)) {
                                        directory.dismissDiscoveryBanner()
                                    }
                                }
                            )
                            .padding(.horizontal, 14)
                            .padding(.top, 6)
                            Spacer()
                        }
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .zIndex(3)
                    }
                }
                .animation(
                    reduceMotion ? .easeInOut(duration: 0.18) : .spring(response: 0.42, dampingFraction: 0.94),
                    value: directory.conversation?.activeStory.id
                )
                .animation(
                    reduceMotion ? .easeInOut(duration: 0.18) : .spring(response: 0.38, dampingFraction: 0.86),
                    value: directory.discoveryBannerStory?.id
                )
                .preferredColorScheme(hasChat && !isNight ? .light : .dark)
                .onChange(of: directory.conversation?.activeStory.id) { _, _ in
                    swipeBackOffset = 0
                    isSwipingBack = false
                }
            }
        }
        .sheet(isPresented: $wallpapers, onDismiss: {
            if pendingPaywall {
                pendingPaywall = false
                profile.showPaywallSheet = true
            }
        }) {
            WallpaperSheetView(
                profile: profile,
                onOpenPaywall: {
                    pendingPaywall = true
                    wallpapers = false
                }
            )
        }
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
                activeLineTheme: targetLine?.activeStory.theme ?? .warmRose,
                onOpenPaywall: {
                    pendingPaywall = true
                    settings = false
                },
                onResetActiveLine: resetHandler(for: targetLine)
            )
        }
        .sheet(isPresented: $lineInfo) {
            if let line = directory.conversation {
                LineInfoSheetView(
                    engine: line,
                    isMuted: profile.isStoryMuted(line.activeStory.id),
                    onToggleMute: { directory.toggleMute(for: line) },
                    onReset: {
                        lineInfo = false
                        directory.reset(line)
                    }
                )
            }
        }
        .sheet(isPresented: $profile.showPaywallSheet, onDismiss: directory.finishPaywall) {
            AllAccessPaywallSheetView(profile: profile)
        }
    }

    @MainActor
    private func closeChat() {
        withAnimation(reduceMotion ? .easeOut(duration: 0.18) : .spring(response: 0.40, dampingFraction: 0.94)) {
            swipeBackOffset = 0
            directory.home()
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

private struct DiscoveryBannerView: View {
    let story: StoryCatalogEntry
    let language: AppLanguage
    let onTap: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        let tr = language == .tr
        let isComingSoon = story.isComingSoon
        let displayName = isComingSoon ? story.title.text(for: language) : story.senderName.text(for: language)
        let kicker = isComingSoon
            ? (tr ? "Yeni hat · Yakında" : "New line · Coming soon")
            : (tr ? "Yeni mesajın var" : "New message")
        let previewText = isComingSoon
            ? story.synopsis.text(for: language)
            : story.invitation.text(for: language)
        let pal = StoryPalette.palette(for: story.theme)
        let avatarTop = pal.keyChosenTop
        let avatarBottom = pal.keyChosenBottom

        Button(action: onTap) {
            HStack(alignment: .center, spacing: 11) {
                Text(String(displayName.prefix(1)))
                    .font(.system(size: 19, weight: .semibold, design: .serif).italic())
                    .foregroundStyle(.white.opacity(0.94))
                    .frame(width: 38, height: 38)
                    .background(
                        LinearGradient(colors: [avatarTop, avatarBottom], startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: Circle()
                    )
                    .overlay(Circle().stroke(.white.opacity(0.24), lineWidth: 1))

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(displayName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(kicker)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(isComingSoon ? Color(red: 0.80, green: 0.87, blue: 0.94) : Color(red: 0.96, green: 0.72, blue: 0.76))
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        Text(tr ? "şimdi" : "now")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.55))
                    }
                    Text(previewText)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.84))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 11)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .background(Color(red: 0.08, green: 0.12, blue: 0.17).opacity(0.76), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(.white.opacity(0.22), lineWidth: 1))
            .shadow(color: .black.opacity(0.36), radius: 18, y: 8)
        }
        .buttonStyle(.plain)
        .gesture(
            DragGesture(minimumDistance: 12)
                .onEnded { value in
                    if value.translation.height < -18 {
                        onDismiss()
                    }
                }
        )
        .accessibilityLabel("\(displayName). \(kicker). \(previewText)")
    }
}

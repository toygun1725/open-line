import SwiftUI
import ImageIO
import UIKit

struct NightInboxView: View {
    @Bindable var directory: LineDirectory
    let onSettings: () -> Void
    var onWallpapers: () -> Void = {}
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var isInboxHidden = false
    @State private var dragOffset: CGFloat = 0
    @State private var hiddenDragOffset: CGFloat = 0
    @State private var swipedStoryID: String? = nil
    @State private var resetCandidate: StoryEngine? = nil
    @State private var inboxScrollOffset: CGFloat = 0

    var body: some View {
        let profile = directory.profile
        let tr = profile.language == .tr
        ZStack {
            if profile.wallpaper == .adalar {
                HourlyCityView().ignoresSafeArea()
                LinearGradient(stops: [
                    .init(color: Color(red: 0.08, green: 0.14, blue: 0.20).opacity(0.40), location: 0),
                    .init(color: .black.opacity(0.32), location: 0.27),
                    .init(color: .clear, location: 0.55),
                    .init(color: .black.opacity(0.16), location: 1)
                ], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            } else {
                StaticDoorWallpaperView().ignoresSafeArea()
                LinearGradient(
                    colors: [.black.opacity(0.28), .clear],
                    startPoint: .top,
                    endPoint: .center
                ).ignoresSafeArea()
            }
            content(profile, tr: tr)
        }
        .foregroundStyle(.white)
        .environment(\.locale, Locale(identifier: tr ? "tr_TR" : "en_US"))
        .confirmationDialog(
            tr ? "Hikâyeyi sıfırla?" : "Reset story?",
            isPresented: Binding(
                get: { resetCandidate != nil },
                set: { if !$0 { resetCandidate = nil } }
            ),
            titleVisibility: .visible,
            presenting: resetCandidate
        ) { candidate in
            Button(tr ? "Sıfırla" : "Reset", role: .destructive) {
                directory.reset(candidate)
                resetCandidate = nil
            }
            Button(tr ? "Vazgeç" : "Cancel", role: .cancel) {
                resetCandidate = nil
            }
        } message: { _ in
            Text(tr
                ? "Bu sohbetteki ilerlemen silinecek ve hikâye baştan başlayacak."
                : "Your progress in this chat will be cleared and the story will start over.")
        }
        .alert(
            directory.comingSoonAlertStory.map {
                tr ? "\($0.title.text(for: .tr)) · Yakında" : "\($0.title.text(for: .en)) · Coming Soon"
            } ?? "",
            isPresented: Binding(
                get: { directory.comingSoonAlertStory != nil },
                set: { if !$0 { directory.comingSoonAlertStory = nil } }
            ),
            presenting: directory.comingSoonAlertStory
        ) { story in
            let following = profile.isInterestedInStory(story.id)
            Button(following
                ? (tr ? "Hatırlatmayı kapat" : "Remove reminder")
                : (tr ? "Çıkınca haber ver" : "Notify me")) {
                profile.toggleStoryInterest(story.id)
                profile.haptics?.triggerChoiceTap()
                directory.comingSoonAlertStory = nil
            }
            Button(tr ? "Tamam" : "OK", role: .cancel) {
                directory.comingSoonAlertStory = nil
            }
        } message: { story in
            let following = profile.isInterestedInStory(story.id)
            Text(following
                ? (tr
                    ? "Bu hat takip listende. Yeni güncellemeyle açıldığında haber vereceğiz."
                    : "This line is on your watchlist. We'll let you know as soon as it launches.")
                : (tr
                    ? "Bu hikâye henüz tamamlanmadı. Hazır olduğunda haber almak ister misin?"
                    : "This story isn't finished yet. Want a reminder when it launches?"))
        }
    }

    private func content(_ profile: PlayerProfile, tr: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image("OpenLineWordmark")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 38)
                    .shadow(color: .black.opacity(0.65), radius: 5, y: 1.5)
                    .shadow(color: .black.opacity(0.35), radius: 12, y: 4)
                    .accessibilityLabel("Open Line")
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                HStack(spacing: 8) {
                    Button(action: onWallpapers) {
                        Image(systemName: "photo.on.rectangle.angled").frame(width: 44, height: 44)
                    }.buttonStyle(.plain).modifier(InboxGlass(radius: 22))
                        .accessibilityLabel(tr ? "Duvar Kâğıtları" : "Wallpapers")
                    Button(action: onSettings) {
                        Image(systemName: "gearshape").frame(width: 44, height: 44)
                    }.buttonStyle(.plain).modifier(InboxGlass(radius: 22))
                        .accessibilityLabel(tr ? "Ayarlar" : "Settings")
                }
            }
            .padding(.horizontal, 6)
            TimelineView(.everyMinute) { time in
                VStack(spacing: 3) {
                    Text(time.date, format: .dateTime.weekday(.wide).day().month(.wide))
                        .font(.title3.weight(.semibold)).tracking(0.4)
                    Text(time.date, style: .time)
                        .font(.system(size: verticalSizeClass == .compact ? 40 : 88, weight: .thin)).monospacedDigit()
                        .minimumScaleFactor(0.62).lineLimit(1)
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .shadow(color: .black.opacity(0.6), radius: 7, y: 2)
            }.padding(.top, verticalSizeClass == .compact ? 0 : 19).padding(.horizontal, 6)
            GeometryReader { area in
                if isInboxHidden {
                    VStack {
                        Spacer()
                        hiddenInboxPill(tr: tr)
                            .padding(.bottom, 18)
                    }
                    .frame(width: area.size.width, height: area.size.height)
                    .contentShape(Rectangle())
                    .offset(y: min(0, hiddenDragOffset))
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .gesture(
                        DragGesture(minimumDistance: 14)
                            .onChanged { value in
                                if value.translation.height < -6,
                                   abs(value.translation.height) > abs(value.translation.width) * 1.15 {
                                    hiddenDragOffset = max(value.translation.height * 0.45, -72)
                                }
                            }
                            .onEnded { value in
                                if value.translation.height < -32,
                                   abs(value.translation.height) > abs(value.translation.width) * 1.15 {
                                    hiddenDragOffset = 0
                                    setInboxHidden(false)
                                } else {
                                    withAnimation(reduceMotion ? nil : .spring(response: 0.25, dampingFraction: 0.85)) {
                                        hiddenDragOffset = 0
                                    }
                                }
                            }
                    )
                } else {
                    let visibleCount = directory.visibleLines.count
                    ScrollView(.vertical) {
                        VStack(spacing: 0) {
                            Color.clear
                                .frame(height: 0)
                                .background(
                                    GeometryReader { proxy in
                                        Color.clear.preference(
                                            key: InboxScrollOffsetKey.self,
                                            value: proxy.frame(in: .named("inboxScroll")).minY
                                        )
                                    }
                                )
                            if visibleCount <= 1 {
                                messages
                                    .padding(.horizontal, 16)
                                    .padding(.bottom, 12)
                                    .frame(minHeight: area.size.height, alignment: .bottom)
                                    .padding(.bottom, min(area.size.height * 0.18, 92))
                            } else {
                                Color.clear
                                    .frame(height: max(72, area.size.height - 168))
                                messages
                                    .padding(.horizontal, 16)
                                    .padding(.bottom, 36)
                            }
                        }
                    }
                    .coordinateSpace(name: "inboxScroll")
                    .onPreferenceChange(InboxScrollOffsetKey.self) { value in
                        inboxScrollOffset = value
                    }
                    .scrollIndicators(.hidden)
                    .offset(y: max(0, dragOffset))
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .simultaneousGesture(
                        DragGesture(minimumDistance: 24, coordinateSpace: .global)
                            .onChanged { value in
                                guard inboxScrollOffset >= -8 else { return }
                                if value.translation.height > 12,
                                   abs(value.translation.height) > abs(value.translation.width) * 1.4 {
                                    dragOffset = min(value.translation.height * 0.45, 96)
                                }
                            }
                            .onEnded { value in
                                guard inboxScrollOffset >= -8 || dragOffset > 0 else { return }
                                if inboxScrollOffset >= -8,
                                   value.translation.height > 72,
                                   abs(value.translation.height) > abs(value.translation.width) * 1.3 {
                                    dragOffset = 0
                                    setInboxHidden(true)
                                } else {
                                    withAnimation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.85)) {
                                        dragOffset = 0
                                    }
                                }
                            }
                    )
                }
            }
            .padding(.horizontal, -16)
        }.padding(.horizontal, 16)
    }

    private func setInboxHidden(_ hidden: Bool) {
        if hidden {
            swipedStoryID = nil
        }
        withAnimation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.86)) {
            isInboxHidden = hidden
        }
    }

    private var unreadSummary: (unreadCount: Int, waitingForReply: Bool) {
        var unread = 0
        var waiting = false
        for line in directory.visibleLines {
            let comingSoon = line.activeStory.isComingSoon
            let locked = !line.activeStory.isFree && !line.isAllAccessUnlocked && !comingSoon
            guard !locked && !comingSoon else { continue }
            unread += line.unreadMessageCount
            if case .awaitingChoice = line.inboxState {
                waiting = true
            }
        }
        return (unread, waiting)
    }

    private func hiddenInboxPill(tr: Bool) -> some View {
        let summary = unreadSummary
        let hasAlert = summary.unreadCount > 0 || summary.waitingForReply
        let label: String
        if summary.unreadCount > 0 {
            label = tr
                ? "\(summary.unreadCount) yeni bildirim var"
                : (summary.unreadCount == 1 ? "1 new notification" : "\(summary.unreadCount) new notifications")
        } else if summary.waitingForReply {
            label = tr ? "Yeni bildirimler var" : "New notifications"
        } else {
            label = tr ? "Bildirimleri göster" : "Show notifications"
        }
        return Button {
            setInboxHidden(false)
        } label: {
            HStack(spacing: 8) {
                if hasAlert {
                    Circle()
                        .fill(Color(red: 0.94, green: 0.56, blue: 0.62))
                        .frame(width: 8, height: 8)
                }
                Text(label)
                    .font(.subheadline.weight(.semibold))
                    .shadow(color: .black.opacity(0.45), radius: 2, y: 1)
                Image(systemName: "chevron.up")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white.opacity(0.85))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .modifier(InboxGlass(radius: 22, shade: Color(red: 0.08, green: 0.13, blue: 0.18), isClearLiquid: true))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private var messages: some View {
        VStack(spacing: 8) {
            ForEach(directory.visibleLines, id: \.activeStory.id) { line in
                let story = line.activeStory
                let comingSoon = story.isComingSoon
                let locked = !story.isFree && !line.isAllAccessUnlocked && !comingSoon
                let canSwipe = line.hasStarted && !locked && !comingSoon
                let isMuted = directory.profile.isStoryMuted(story.id)
                let isInterested = directory.profile.isInterestedInStory(story.id)
                let expanded = directory.expandedID == story.id
                let tr = directory.profile.language == .tr
                SwipeableInboxRow(
                    storyID: story.id,
                    canSwipe: canSwipe,
                    isMuted: isMuted,
                    tr: tr,
                    swipedStoryID: $swipedStoryID,
                    onTapCard: {
                        if swipedStoryID == story.id {
                            withAnimation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.85)) {
                                swipedStoryID = nil
                            }
                        } else {
                            swipedStoryID = nil
                            directory.open(line)
                        }
                    },
                    onToggleMute: {
                        directory.toggleMute(for: line)
                    },
                    onRequestReset: {
                        resetCandidate = line
                    }
                ) {
                    InboxMessageView(
                        line: line,
                        expanded: expanded,
                        isMuted: isMuted,
                        isInterested: isInterested,
                        onExpand: {
                            swipedStoryID = nil
                            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                                directory.expandedID = expanded ? nil : story.id
                            }
                        },
                        onOpen: {
                            if swipedStoryID == story.id {
                                withAnimation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.85)) {
                                    swipedStoryID = nil
                                }
                            } else {
                                swipedStoryID = nil
                                directory.open(line)
                            }
                        }
                    )
                }
            }
        }
    }
}

private struct InboxScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

private struct InboxGlass: ViewModifier {
    let radius: CGFloat
    var shade = Color(red: 0.08, green: 0.13, blue: 0.18)
    var isClearLiquid = true
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    @ViewBuilder
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        if reduceTransparency {
            content.background(shade, in: shape)
        } else if #available(iOS 26.0, *) {
            if isClearLiquid {
                content.glassEffect(.clear.tint(shade.opacity(0.24)).interactive(), in: shape)
                    .environment(\.colorScheme, .dark)
            } else {
                content.glassEffect(.regular.tint(shade.opacity(0.32)), in: shape)
                    .environment(\.colorScheme, .dark)
            }
        } else {
            content
                .background(shade.opacity(isClearLiquid ? 0.24 : 0.38), in: shape)
                .background(isClearLiquid ? .ultraThinMaterial : .thinMaterial, in: shape)
                .overlay(
                    shape.strokeBorder(
                        LinearGradient(
                            colors: [.white.opacity(0.46), .white.opacity(0.10), .white.opacity(0.24)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.9
                    )
                    .allowsHitTesting(false)
                )
                .shadow(color: .black.opacity(0.24), radius: 14, y: 6)
                .environment(\.colorScheme, .dark)
        }
    }
}

private struct StaticDoorWallpaperView: View {
    var body: some View {
        Color(red: 0.08, green: 0.02, blue: 0.02)
            .overlay {
                Image("DoorWallpaper")
                    .resizable()
                    .scaledToFill()
            }
            .clipped()
            .accessibilityHidden(true)
    }
}

private struct HourlyCityView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var frame: (hour: Int, image: UIImage)?

    var body: some View {
        TimelineView(.everyMinute) { context in
            let hour = Calendar.autoupdatingCurrent.component(.hour, from: context.date)
            Color(red: 0.05, green: 0.08, blue: 0.11)
                .overlay {
                    ZStack {
                        Image("NightCity").resizable().scaledToFill()
                        if let frame {
                            Image(uiImage: frame.image).resizable().scaledToFill()
                                .id(frame.hour)
                                .transition(.opacity)
                        }
                    }
                }
                .clipped()
                .onChange(of: hour, initial: true) { _, hour in
                    let name = String(format: "%02d", hour)
                    let next = Bundle.main.url(forResource: name, withExtension: "webp", subdirectory: "wallpapers")
                        .flatMap { CGImageSourceCreateWithURL($0 as CFURL, nil) }
                        .flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) }
                        .map { UIImage(cgImage: $0) }
                    if let next {
                        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.45)) { frame = (hour, next) }
                    }
                }
        }.accessibilityHidden(true)
    }
}

private struct SwipeableInboxRow<Content: View>: View {
    let storyID: String
    let canSwipe: Bool
    let isMuted: Bool
    let tr: Bool
    @Binding var swipedStoryID: String?
    let onTapCard: () -> Void
    let onToggleMute: () -> Void
    let onRequestReset: () -> Void
    @ViewBuilder let content: () -> Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dragX: CGFloat = 0

    private let actionWidth: CGFloat = 156

    private var isOpen: Bool { swipedStoryID == storyID }

    private var currentOffset: CGFloat {
        guard canSwipe else { return 0 }
        let base = isOpen ? -actionWidth : 0
        return min(0, max(-actionWidth - 20, base + dragX))
    }

    private var revealedWidth: CGFloat {
        max(0, -currentOffset)
    }

    var body: some View {
        if !canSwipe {
            content()
        } else {
            ZStack(alignment: .trailing) {
                if revealedWidth > 2 {
                    HStack(spacing: 8) {
                        Button {
                            close()
                            onToggleMute()
                        } label: {
                            VStack(spacing: 4) {
                                Image(systemName: isMuted ? "bell.fill" : "bell.slash.fill")
                                    .font(.body.weight(.semibold))
                                Text(tr ? (isMuted ? "Sesi Aç" : "Sessize Al") : (isMuted ? "Unmute" : "Mute"))
                                    .font(.caption2.weight(.semibold))
                                    .lineLimit(1)
                            }
                            .foregroundStyle(.white)
                            .frame(width: 74)
                            .frame(maxHeight: .infinity)
                            .background(
                                Color(red: 0.22, green: 0.26, blue: 0.34).opacity(0.92),
                                in: RoundedRectangle(cornerRadius: 20, style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)

                        Button {
                            close()
                            onRequestReset()
                        } label: {
                            VStack(spacing: 4) {
                                Image(systemName: "arrow.counterclockwise")
                                    .font(.body.weight(.semibold))
                                Text(tr ? "Sıfırla" : "Reset")
                                    .font(.caption2.weight(.semibold))
                                    .lineLimit(1)
                            }
                            .foregroundStyle(.white)
                            .frame(width: 74)
                            .frame(maxHeight: .infinity)
                            .background(
                                Color(red: 0.84, green: 0.22, blue: 0.24).opacity(0.94),
                                in: RoundedRectangle(cornerRadius: 20, style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                    .frame(width: actionWidth)
                    .opacity(min(1, Double(revealedWidth / 44)))
                }

                content()
                    .overlay(
                        HorizontalSwipeOverlay(
                            onTap: onTapCard,
                            onPanChanged: { dx in
                                dragX = dx
                            },
                            onPanEnded: { dx, velocityX in
                                let shouldOpen: Bool
                                if isOpen {
                                    shouldOpen = dx < 38 && velocityX < 280
                                } else {
                                    shouldOpen = dx < -44 || velocityX < -280
                                }
                                withAnimation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.85)) {
                                    dragX = 0
                                    swipedStoryID = shouldOpen ? storyID : nil
                                }
                            },
                            onPanCancelled: {
                                withAnimation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.85)) {
                                    dragX = 0
                                }
                            }
                        )
                    )
                    .offset(x: currentOffset)
            }
            .clipped()
            .accessibilityAction(named: tr ? (isMuted ? "Sesi Aç" : "Sessize Al") : (isMuted ? "Unmute" : "Mute")) {
                onToggleMute()
            }
            .accessibilityAction(named: tr ? "Hikâyeyi Sıfırla" : "Reset Story") {
                onRequestReset()
            }
        }
    }

    private func close() {
        withAnimation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.85)) {
            dragX = 0
            if swipedStoryID == storyID {
                swipedStoryID = nil
            }
        }
    }
}

private struct HorizontalSwipeOverlay: UIViewRepresentable {
    let onTap: () -> Void
    let onPanChanged: (CGFloat) -> Void
    let onPanEnded: (CGFloat, CGFloat) -> Void
    let onPanCancelled: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onTap: onTap, onPanChanged: onPanChanged, onPanEnded: onPanEnded, onPanCancelled: onPanCancelled)
    }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .clear
        view.isAccessibilityElement = false

        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePan(_:)))
        pan.delegate = context.coordinator
        pan.cancelsTouchesInView = true

        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap))
        tap.require(toFail: pan)

        view.addGestureRecognizer(pan)
        view.addGestureRecognizer(tap)
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.onTap = onTap
        context.coordinator.onPanChanged = onPanChanged
        context.coordinator.onPanEnded = onPanEnded
        context.coordinator.onPanCancelled = onPanCancelled
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var onTap: () -> Void
        var onPanChanged: (CGFloat) -> Void
        var onPanEnded: (CGFloat, CGFloat) -> Void
        var onPanCancelled: () -> Void

        init(onTap: @escaping () -> Void,
             onPanChanged: @escaping (CGFloat) -> Void,
             onPanEnded: @escaping (CGFloat, CGFloat) -> Void,
             onPanCancelled: @escaping () -> Void) {
            self.onTap = onTap
            self.onPanChanged = onPanChanged
            self.onPanEnded = onPanEnded
            self.onPanCancelled = onPanCancelled
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let pan = gestureRecognizer as? UIPanGestureRecognizer else { return true }
            let v = pan.velocity(in: pan.view)
            return abs(v.x) > abs(v.y) * 1.25
        }

        @objc func handleTap() {
            onTap()
        }

        @objc func handlePan(_ pan: UIPanGestureRecognizer) {
            let refView = pan.view?.window ?? pan.view
            let dx = pan.translation(in: refView).x
            switch pan.state {
            case .began, .changed:
                onPanChanged(dx)
            case .ended:
                let vx = pan.velocity(in: refView).x
                onPanEnded(dx, vx)
            case .cancelled, .failed:
                onPanCancelled()
            default:
                break
            }
        }
    }
}

private struct InboxMessageView: View {
    let line: StoryEngine
    let expanded: Bool
    let isMuted: Bool
    let isInterested: Bool
    let onExpand: () -> Void
    let onOpen: () -> Void

    var body: some View {
        let s = line.activeStory
        let lang = line.language
        let tr = lang == .tr
        let comingSoon = s.isComingSoon
        let locked = !s.isFree && !line.isAllAccessUnlocked && !comingSoon
        let sender = s.senderName.text(for: lang)
        let titleText = s.title.text(for: lang)
        let knowsSender = !comingSoon && line.hasPlayerReplied
        let primaryHeading = knowsSender ? sender : titleText
        let secondaryHeading: String? = comingSoon
            ? s.subtitle.text(for: lang)
            : (knowsSender ? titleText : nil)
        let direct = line.hasStarted && !locked && !comingSoon
        let latest = line.latestMessage
        let unread = line.unreadMessageCount
        let inboxState = line.inboxState
        let endingsCount = line.unlockedEndings.count
        let totalEndings = max(1, s.endings.count)
        let stackLayers = (!locked && !comingSoon && !expanded) ? min(2, max(0, unread - 1)) : 0
        ZStack(alignment: .bottom) {
            if stackLayers >= 2 {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(line.palette.windowTop.opacity(0.46))
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(.white.opacity(0.22), lineWidth: 0.85)
                    )
                    .frame(height: 30)
                    .padding(.horizontal, 22)
                    .offset(y: 11.5)
                    .opacity(0.72)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            if stackLayers >= 1 {
                RoundedRectangle(cornerRadius: 21, style: .continuous)
                    .fill(line.palette.windowTop.opacity(0.56))
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 21, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 21, style: .continuous)
                            .strokeBorder(.white.opacity(0.30), lineWidth: 0.9)
                    )
                    .frame(height: 30)
                    .padding(.horizontal, 11)
                    .offset(y: 6)
                    .opacity(0.88)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }

            VStack(alignment: .leading, spacing: 0) {
                Button(action: direct ? onOpen : onExpand) {
                    HStack(alignment: .top, spacing: 12) {
                        Text(String(primaryHeading.prefix(1)))
                            .font(.system(.title2, design: .serif).italic())
                            .frame(width: 42, height: 42)
                            .background(
                                LinearGradient(colors: [line.palette.keyChosenTop, line.palette.keyChosenBottom],
                                               startPoint: .topLeading, endPoint: .bottomTrailing),
                                in: Circle()
                            )
                            .overlay(Circle().strokeBorder(.white.opacity(0.24), lineWidth: 0.9))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(primaryHeading)
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(.white)
                                .tracking(-0.2)
                            if secondaryHeading != nil || (endingsCount > 0 && !comingSoon) {
                                HStack(spacing: 6) {
                                    if let secondaryHeading {
                                        Text(secondaryHeading)
                                            .font(.caption.weight(.medium))
                                            .foregroundStyle(line.palette.windowSignal)
                                    }
                                    if endingsCount > 0 && !comingSoon {
                                        endingsBadge(count: endingsCount, total: totalEndings, tr: tr)
                                    }
                                }
                            }
                            Text(comingSoon ? s.synopsis.text(for: lang) : (latest?.text ?? s.invitation.text(for: lang)))
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.82))
                                .lineLimit(expanded ? nil : 2)
                        }
                        .shadow(color: .black.opacity(0.45), radius: 2, y: 1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        VStack(alignment: .trailing, spacing: 6) {
                            if comingSoon {
                                HStack(spacing: 4) {
                                    if isInterested {
                                        Image(systemName: "bell.fill")
                                            .font(.system(size: 9.5, weight: .semibold))
                                    }
                                    Text(isInterested ? (tr ? "Takipte" : "Following") : (tr ? "Yakında" : "Soon"))
                                }
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(isInterested ? .black : line.palette.windowSignal)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(
                                    isInterested ? line.palette.windowSignal : Color.white.opacity(0.11),
                                    in: Capsule()
                                )
                            } else if !locked {
                                statePill(for: inboxState, latestDate: latest?.date, tr: tr)
                            }
                            HStack(spacing: 6) {
                                if !locked && !comingSoon && isMuted {
                                    Image(systemName: "bell.slash.fill")
                                        .font(.caption)
                                        .foregroundStyle(.white.opacity(0.68))
                                        .accessibilityLabel(tr ? "Sessizde" : "Muted")
                                }
                                Image(systemName: locked ? "lock" : expanded ? "chevron.down" : "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .accessibilityHidden(!locked)
                                    .accessibilityLabel(tr ? "Kilitli" : "Locked")
                            }
                        }
                        .foregroundStyle(.white.opacity(0.84))
                        .padding(.top, 3)
                    }.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityValue(unread > 1 && !locked && !comingSoon
                    ? (tr ? "\(unread) okunmamış mesaj" : "\(unread) unread messages")
                    : "")
                if expanded && !direct {
                    Divider().overlay(.white.opacity(0.2)).padding(.vertical, 10)
                    if !comingSoon {
                        Text(s.synopsis.text(for: lang)).font(.subheadline)
                    }
                    if endingsCount > 0 && !comingSoon {
                        endingsBadge(count: endingsCount, total: totalEndings, tr: tr)
                            .padding(.top, 8)
                    }
                    if locked {
                        Text(line.profile.monetization.displayPrice).font(.caption).padding(.top, 6)
                    }
                    Button(action: onOpen) {
                        Text(actionTitle(locked: locked, tr: tr))
                            .font(AppTypography.action(size: 15, weight: .bold))
                            .frame(maxWidth: .infinity, minHeight: 46)
                            .foregroundStyle(line.palette.keyChosenText)
                            .modifier(LiquidPrimaryButtonSurface(palette: line.palette))
                    }
                    .buttonStyle(LiquidSpringButtonStyle())
                    .padding(.top, comingSoon ? 2 : 10)
                }
            }
            .padding(13)
            .modifier(InboxGlass(radius: 22, shade: line.palette.windowTop))
            .shadow(color: .black.opacity(0.24), radius: 9, y: 5)
        }
        .padding(.bottom, CGFloat(stackLayers) * 6)
    }

    @ViewBuilder
    private func statePill(for state: LineInboxState, latestDate: Date?, tr: Bool) -> some View {
        switch state {
        case .waiting(let start, let end) where start <= end:
            HStack(spacing: 4) {
                Image(systemName: "clock")
                Text(timerInterval: start...end, countsDown: true)
                    .monospacedDigit()
            }
            .font(.caption2.weight(.semibold))
            .foregroundStyle(line.palette.windowSignal)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(Color.white.opacity(0.11), in: Capsule())

        case .awaitingChoice:
            HStack(spacing: 4) {
                Circle()
                    .fill(line.palette.windowSignal)
                    .frame(width: 6, height: 6)
                Text(tr ? "Yanıt bekliyor" : "Your turn")
            }
            .font(.caption2.weight(.semibold))
            .foregroundStyle(line.palette.windowSignal)

        case .awaitingGate:
            Text(tr ? "Perde arası" : "Act break")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(line.palette.windowSignal)

        case .ended:
            Text(tr ? "Tamamlandı" : "Completed")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.75))

        default:
            if let latestDate {
                Text(latestDate, style: .time)
                    .font(.caption2)
                    .monospacedDigit()
            }
        }
    }

    private func endingsBadge(count: Int, total: Int, tr: Bool) -> some View {
        HStack(spacing: 4) {
            ForEach(0..<total, id: \.self) { index in
                Circle()
                    .fill(index < count ? line.palette.windowSignal : Color.white.opacity(0.28))
                    .frame(width: 5, height: 5)
            }
            Text(tr ? "\(count)/\(total) Son" : "\(count)/\(total) Endings")
                .font(.caption2.weight(.medium))
                .foregroundStyle(.white.opacity(0.78))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(tr ? "\(total) sondan \(count) tanesi keşfedildi" : "\(count) of \(total) endings discovered")
    }

    private func actionTitle(locked: Bool, tr: Bool) -> String {
        if locked { return tr ? "Tam Erişimi aç" : "Unlock All Access" }
        return tr ? "Hatta bağlan" : "Connect"
    }
}

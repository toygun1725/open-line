import SwiftUI

struct ReceiverTimelineView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    @Bindable var engine: StoryEngine
    let canRead: Bool
    let onHome: () -> Void
    let onSettings: () -> Void
    var paletteOverride: StoryPalette? = nil
    @State private var divider: UUID?
    @State private var followsTail = true
    @State private var reading = false
    @State private var hasPosition = false
    @State private var previousTop: CGFloat?

    var body: some View {
        let palette = paletteOverride ?? engine.palette
        let visible = engine.visibleEvents
        let typing = engine.isSenderTyping
        let lastRowID: String? = typing ? "typing-\(visible.count)" :
            (engine.activeDelayEvent != nil ? "active-delay-banner" : visible.last?.id.uuidString)
        let newestMessageID = visible.last(where: {
            if case .message = $0.kind { return true }
            return false
        })?.id
        let showJumpButton: Bool = {
            guard !followsTail, let newestMessageID,
                  let index = visible.lastIndex(where: { $0.id == newestMessageID }) else { return false }
            return index > (engine.lastReadMessageIndex ?? -1)
        }()

        GeometryReader { viewport in
          ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 5) {
                    ForEach(Array(visible.enumerated()), id: \.element.id) { index, event in
                        let previous = index > 0 ? visible[index - 1].kind : nil
                        let next = index + 1 < visible.count ? visible[index + 1].kind : nil
                        VStack(spacing: 4) {
                            if event.id == divider {
                                HStack {
                                    Rectangle().frame(height: 1)
                                    Text(engine.language == .tr ? "Yeni mesajlar" : "New messages")
                                        .font(.caption.weight(.semibold)).fixedSize()
                                    Rectangle().frame(height: 1)
                                }
                                .foregroundStyle(palette.accent)
                                .padding(.vertical, 6)
                            }
                            eventRow(
                                for: event,
                                previous: previous,
                                next: next,
                                isNewestMessage: event.id == newestMessageID,
                                palette: palette
                            )
                        }
                        .background {
                            if reading, case .message = event.kind {
                                GeometryReader { row in
                                    Color.clear.preference(key: MessageFrames.self,
                                        value: [index: row.frame(in: .named("conversation"))])
                                }
                            }
                        }
                        .id(event.id.uuidString)
                    }

                    if typing {
                        let sender = engine.activeStory.senderName.text(for: engine.language)
                        TypingIndicator(label: sender + (engine.language == .tr ? " yazıyor…" : " is typing…"), palette: palette)
                            .id("typing-\(visible.count)")
                    }
                    if engine.adFailed {
                        Text(engine.language == .tr ? "Reklam yüklenemedi. Tekrar deneyebilirsin." : "Ad unavailable. Please try again.")
                            .font(.footnote).foregroundStyle(palette.inkPrimary)
                    }
                    if let activeDelay = engine.activeDelayEvent,
                       case .delayStart(let spec, let startDate, let endDate) = activeDelay.kind {
                        ActiveDelayBannerView(
                            spec: spec,
                            startDate: startDate,
                            endDate: endDate,
                            language: engine.language,
                            palette: palette,
                            isPaid: engine.isAllAccessUnlocked,
                            didReduceByAd: engine.didReduceActiveWaitByAd,
                            isWatchingAd: engine.isWatchingAd,
                            onReduceWaitByAd: { Task { await engine.watchAdToReduceWait() } },
                            onSkipWait: { _ = engine.skipActiveWait() },
                            onOpenPaywall: { engine.profile.showPaywallSheet = true }
                        )
                        .id("active-delay-banner")
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 8)
                .padding(.bottom, showJumpButton ? 64 : 18)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: visible.count)
                .background {
                    GeometryReader { content in
                        Color.clear.preference(key: FeedFrame.self, value: content.frame(in: .named("conversation")))
                    }
                }
            }
            .coordinateSpace(name: "conversation")
            .task(id: phase == .active && canRead && !engine.isWatchingAd) {
                reading = false
                guard phase == .active, canRead, !engine.isWatchingAd else { return }
                engine.syncClock()
                // Legacy saves have no reliable reading position. Start those at the tail once.
                let first = firstUnreadMessage(in: engine.visibleEvents)
                if let first {
                    divider = first.id
                    followsTail = false
                }
                await Task.yield()
                guard !Task.isCancelled else { return }
                if let first {
                    proxy.scrollTo(first.id.uuidString, anchor: UnitPoint(x: 0.5, y: 0.24))
                } else if !hasPosition, let lastRowID {
                    proxy.scrollTo(lastRowID, anchor: .bottom)
                }
                hasPosition = true
                reading = true
            }
            .onPreferenceChange(FeedFrame.self) { frame in
                let nearEnd = frame.maxY <= viewport.size.height + 40
                if reading, nearEnd || previousTop.map({ frame.minY > $0 + 0.5 }) == true {
                    followsTail = nearEnd
                }
                previousTop = frame.minY
            }
            .onPreferenceChange(MessageFrames.self) { frames in
                guard reading, phase == .active, canRead, !engine.isWatchingAd else { return }
                if let index = frames.filter({ _, frame in
                    frame.height > 0 && min(frame.maxY, viewport.size.height) - max(frame.minY, 0) >= min(32, frame.height)
                }).keys.max() {
                    engine.markRead(through: index)
                }
            }
            .onChange(of: lastRowID) { _, lastID in
                guard reading, phase == .active, canRead, !engine.isWatchingAd else { return }
                if followsTail, let lastID {
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) {
                        proxy.scrollTo(lastID, anchor: .bottom)
                    }
                } else if divider == nil {
                    divider = firstUnreadMessage(in: visible)?.id
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if showJumpButton {
                    Button {
                        followsTail = true
                        if let lastRowID { proxy.scrollTo(lastRowID, anchor: .bottom) }
                    } label: {
                        Label(engine.language == .tr ? "Yeni mesaja git" : "Jump to new message", systemImage: "arrow.down")
                            .font(.footnote.weight(.semibold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .foregroundStyle(palette.keyChosenText)
                            .background(palette.keyChosenBottom, in: Capsule())
                            .overlay(Capsule().strokeBorder(.white.opacity(0.24), lineWidth: 1))
                            .shadow(color: .black.opacity(0.18), radius: 6, y: 3)
                    }
                    .padding(10)
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                ChronoWindowView(
                    palette: palette,
                    theme: engine.activeStory.theme,
                    language: engine.language,
                    storyTitle: engine.activeStory.title.text(for: engine.language),
                    metricLabel: engine.activeStory.metricLabel.text(for: engine.language),
                    stageLabels: engine.activeStory.stageLabels.map { $0.text(for: engine.language) },
                    signalCode: engine.activeStory.signalCode,
                    currentStage: engine.activeStageIndex,
                    integrityPercent: engine.integrityPercent,
                    activeDelay: engine.activeDelayEvent,
                    onHome: onHome,
                    onTapSettings: onSettings
                )
                .padding(.horizontal, 12)
                .padding(.top, 4)
                .padding(.bottom, 6)
            }
          }
        }
    }

    private func firstUnreadMessage(in events: [ScheduledEvent]) -> ScheduledEvent? {
        guard let cursor = engine.lastReadMessageIndex else { return nil }
        return events.enumerated().first { index, event in
            if index > cursor, case .message = event.kind { return true }
            return false
        }?.element
    }

    @ViewBuilder
    private func eventRow(for event: ScheduledEvent, previous: ScheduledEvent.EventKind?, next: ScheduledEvent.EventKind?,
                          isNewestMessage: Bool, palette: StoryPalette) -> some View {
        switch event.kind {
        case .message(let text, let glitchLevel, _, let integritySnapshot):
            let resolved = StoryLoader.interpolate(
                text.text(for: engine.language),
                variables: event.stateSnapshot
            )
            let hasPrev = continuesMessageGroup(previous)
            let hasNext = continuesMessageGroup(next)
            let position: MessageGroupPosition = switch (hasPrev, hasNext) {
            case (false, false): .single
            case (false, true): .first
            case (true, true): .middle
            case (true, false): .last
            }
            VStack(alignment: .leading, spacing: 5) {
                if !hasPrev {
                    Text(engine.activeStory.senderName.text(for: engine.language))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.accent)
                        .padding(.leading, 2)
                        .padding(.top, 6)
                }
                LedgerPlateView(
                    text: resolved,
                    fontStyle: engine.fontStyle,
                    palette: palette,
                    isActiveNewest: isNewestMessage,
                    glitchLevel: glitchLevel,
                    integrity: isNewestMessage ? engine.integrityPercent : integritySnapshot,
                    groupPosition: position,
                    timestamp: (position == .single || position == .last) ? event.fireDate : nil,
                    baseTextSize: engine.profile.chatTextSize.pointSize
                )
            }
            .transition(.asymmetric(insertion: .opacity.combined(with: .offset(y: 6)), removal: .identity))

        case .system(let text, let severity):
            let resolved = StoryLoader.interpolate(
                text.text(for: engine.language),
                variables: event.stateSnapshot
            )
            TelemetryDividerView(
                text: resolved,
                severity: severity,
                palette: palette,
                usesEditorialStyle: palette.usesEditorialSystemRow
            )

        case .delayStart:
            EmptyView()

        case .actBreakGate(let completedAct, let nextAct, let title, let subtitle, _, let isCleared):
            ActBreakGateCardView(
                completedAct: completedAct,
                nextAct: nextAct,
                title: title.text(for: engine.language),
                subtitle: subtitle.text(for: engine.language),
                isCleared: isCleared,
                isWatchingAd: engine.isWatchingAd,
                priceDisplay: engine.profile.monetization.displayPrice,
                language: engine.language,
                fontStyle: engine.fontStyle,
                palette: palette,
                onWatchAd: {
                    Task { await engine.watchAdAndContinueActBreak(eventID: event.id) }
                },
                onOpenPaywall: {
                    engine.profile.showPaywallSheet = true
                }
            )

        case .choicePrompt(let choiceKind, let options):
            ChronoSwitchBayView(
                options: options,
                choiceKind: choiceKind,
                chosenIndex: event.chosenOptionIndex,
                language: engine.language,
                replyFontStyle: engine.profile.replyFontStyle,
                palette: palette,
                baseTextSize: engine.profile.chatTextSize.pointSize,
                onSelect: { optionIdx in
                    engine.selectChoice(eventID: event.id, optionIndex: optionIdx)
                }
            )

        case .ending(let endingId, let title, let summary):
            let meta = engine.activeStory.endings[endingId]
            let badgeText = meta?.badge.text(for: engine.language) ?? endingId.uppercased()
            let isNegative = meta?.isNegative ?? false
            EndingCardView(
                badgeLabel: badgeText,
                isNegative: isNegative,
                title: title.text(for: engine.language),
                summary: summary.text(for: engine.language),
                currentEndingID: endingId,
                allEndings: engine.activeStory.endings,
                unlockedEndings: engine.unlockedEndings,
                language: engine.language,
                fontStyle: engine.fontStyle,
                palette: palette,
                isPaid: engine.isAllAccessUnlocked,
                isWatchingAd: engine.isWatchingAd,
                priceDisplay: engine.profile.monetization.displayPrice,
                onOpenPaywall: { engine.profile.showPaywallSheet = true },
                onHome: onHome,
                onRestart: { Task { await engine.replay(eventID: event.id) } }
            )
        }
    }

    private func continuesMessageGroup(_ previous: ScheduledEvent.EventKind?) -> Bool {
        if case .message? = previous { return true }
        return false
    }
}

private struct FeedFrame: PreferenceKey {
    static let defaultValue = CGRect.zero
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) { value = nextValue() }
}

private struct MessageFrames: PreferenceKey {
    static let defaultValue: [Int: CGRect] = [:]
    static func reduce(value: inout [Int: CGRect], nextValue: () -> [Int: CGRect]) {
        value.merge(nextValue(), uniquingKeysWith: { _, new in new })
    }
}

private struct TypingIndicator: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let label: String
    let palette: StoryPalette

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: palette.bubbleOuterRadius, style: .continuous)
        HStack(spacing: 0) {
            HStack(spacing: 8) {
                TimelineView(.animation(minimumInterval: 1.0 / 20, paused: reduceMotion)) { context in
                    HStack(spacing: 3) {
                        ForEach(0..<3) { index in
                            let time = context.date.timeIntervalSinceReferenceDate - Double(index) * 0.14
                            let pulse = reduceMotion ? 0 : max(0, sin(time * 2 * .pi / 1.2))
                            Circle().frame(width: 4, height: 4)
                                .opacity(0.55 + pulse * 0.45)
                                .offset(y: -2 * pulse)
                        }
                    }
                }
                .accessibilityHidden(true)
                Text(label).font(.subheadline)
            }
            .foregroundStyle(palette.inkTelemetry)
            .padding(.vertical, 8)
            .padding(.horizontal, 12)
            .background(palette.plateTop, in: shape)
            .overlay(shape.strokeBorder(palette.plateBorder, lineWidth: 1))
            Spacer(minLength: 48)
        }
        .padding(.top, 4)
    }
}

private struct ActiveDelayBannerView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let spec: LiveActivitySpec
    let startDate: Date
    let endDate: Date
    let language: AppLanguage
    let palette: StoryPalette
    let isPaid: Bool
    let didReduceByAd: Bool
    let isWatchingAd: Bool
    let onReduceWaitByAd: () -> Void
    let onSkipWait: () -> Void
    let onOpenPaywall: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        let tr = language == .tr
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                TimelineView(.animation(minimumInterval: 1.0 / 12, paused: reduceMotion)) { context in
                    let pulse = reduceMotion ? 0.85 : (0.45 + 0.55 * abs(sin(context.date.timeIntervalSinceReferenceDate * 1.6)))
                    Circle()
                        .fill(palette.accent)
                        .frame(width: 7, height: 7)
                        .opacity(pulse)
                }
                .accessibilityHidden(true)

                Text(spec.statusBody.text(for: language))
                    .font(AppTypography.control(style: .editorial, size: 13.5, weight: .semibold))
                    .foregroundStyle(palette.inkPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)

                if startDate <= endDate {
                    Text(timerInterval: startDate...endDate, countsDown: true)
                        .font(.footnote.monospacedDigit().weight(.bold))
                        .foregroundStyle(palette.accent)
                        .multilineTextAlignment(.trailing)
                        .lineLimit(1)
                        .frame(width: 76, alignment: .trailing)
                }
            }

            Label(
                tr
                    ? "Uygulamayı kapatabilirsin — yeni mesaj geldiğinde bildirim alacaksın."
                    : "You can lock your phone — we'll notify you when a new message arrives.",
                systemImage: "bell.badge"
            )
            .font(.caption)
            .foregroundStyle(palette.inkTelemetry)
            .fixedSize(horizontal: false, vertical: true)

            if isPaid {
                Button(action: onSkipWait) {
                    HStack(spacing: 6) {
                        Image(systemName: "forward.end.fill")
                            .font(.caption.weight(.semibold))
                        Text(tr ? "Beklemeyi geç" : "Skip wait")
                            .font(AppTypography.control(style: .editorial, size: 13, weight: .semibold))
                    }
                    .foregroundStyle(palette.keyChosenText)
                    .frame(maxWidth: .infinity, minHeight: 40)
                    .background(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [palette.keyChosenTop, palette.keyChosenBottom],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    )
                }
                .buttonStyle(.plain)
            } else {
                if !didReduceByAd {
                    Button(action: onReduceWaitByAd) {
                        HStack(spacing: 6) {
                            if isWatchingAd {
                                ProgressView()
                                    .tint(palette.keyChosenText)
                                Text(tr ? "Reklam oynatılıyor..." : "Playing ad...")
                            } else {
                                Image(systemName: "play.rectangle.fill")
                                    .font(.caption.weight(.semibold))
                                Text(tr ? "Reklam izle · 15 dk kısalt" : "Watch ad · Skip 15 min")
                            }
                        }
                        .font(AppTypography.control(style: .editorial, size: 13, weight: .semibold))
                        .foregroundStyle(palette.keyChosenText)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [palette.keyChosenTop, palette.keyChosenBottom],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(isWatchingAd)
                } else {
                    Label(
                        tr ? "Bu beklemede 15 dk kısaltıldı" : "15 min skipped for this wait",
                        systemImage: "checkmark.circle.fill"
                    )
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.accent)
                }

                Button(action: onOpenPaywall) {
                    HStack(spacing: 6) {
                        Image(systemName: "forward.end")
                            .font(.caption.weight(.semibold))
                        Text(tr ? "Tam Erişim ile beklemeyi geç" : "Skip wait with All-Access")
                            .font(AppTypography.control(style: .editorial, size: 12.5, weight: .semibold))
                    }
                    .foregroundStyle(palette.accent)
                    .frame(maxWidth: .infinity, minHeight: 38)
                    .background(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(palette.plateBorder, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                .disabled(isWatchingAd)
            }
        }
        .padding(12)
        .background(palette.plateTop.opacity(0.92), in: shape)
        .overlay(shape.strokeBorder(palette.plateBorder, lineWidth: 1))
        .padding(.top, 8)
    }
}

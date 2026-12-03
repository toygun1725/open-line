import SwiftUI

struct ChronoWindowView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    let palette: StoryPalette
    let theme: StoryThemeID
    let language: AppLanguage
    let senderName: String
    let storyTitle: String
    var knowsSender = true
    let metricLabel: String
    let stageLabels: [String]
    let signalCode: String
    let currentStage: Int
    let integrityPercent: Int
    let activeDelay: ScheduledEvent?
    var hasNewLineBadge = false
    var onTapInfo: () -> Void = {}
    let onHome: () -> Void
    let onTapSettings: () -> Void
    @State private var moodPulse = false
    @State private var moodPulseColor: Color? = nil

    private var accentColor: Color {
        integrityPercent < 35 ? Color(red: 0.97, green: 0.44, blue: 0.44) : palette.windowSignal
    }

    private var activeStageName: String {
        guard !stageLabels.isEmpty else { return "" }
        let idx = max(0, min(stageLabels.count - 1, currentStage - 1))
        return stageLabels[idx]
    }

    private var stageProgress: some View {
        let count = max(1, stageLabels.isEmpty ? 4 : stageLabels.count)
        return HStack(spacing: 7) {
            ForEach(0..<count, id: \.self) { index in
                let step = index + 1
                let filled = step <= currentStage
                let isCurrent = step == currentStage
                VStack(spacing: 4) {
                    Capsule()
                        .fill(filled ? accentColor : Color.white.opacity(0.16))
                        .frame(height: 5)
                    if index < stageLabels.count {
                        Text(stageLabels[index])
                            .font(.system(size: 10.5, weight: isCurrent ? .bold : .medium))
                            .foregroundStyle(isCurrent ? .white : (filled ? .white.opacity(0.82) : .white.opacity(0.48)))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(language == .tr
            ? "Aşama \(currentStage) / \(count), \(activeStageName)"
            : "Stage \(currentStage) of \(count), \(activeStageName)")
    }

    private var moodGauge: some View {
        StoryMoodGaugeView(
            theme: theme,
            palette: palette,
            metricLabel: metricLabel,
            integrityPercent: integrityPercent,
            language: language,
            pulse: moodPulse,
            pulseColor: moodPulseColor
        )
        .onChange(of: integrityPercent) { oldValue, newValue in
            guard !reduceMotion, abs(newValue - oldValue) >= 2 else { return }
            moodPulseColor = newValue > oldValue
                ? Color(red: 0.53, green: 0.94, blue: 0.67)
                : Color(red: 0.98, green: 0.55, blue: 0.44)
            moodPulse = true
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(620))
                moodPulse = false
            }
        }
    }

    @ViewBuilder
    private var countdown: some View {
        if let activeDelay,
           case .delayStart(_, let startDate, let endDate) = activeDelay.kind,
           startDate <= endDate {
            HStack(spacing: 4) {
                Image(systemName: "clock")
                    .accessibilityHidden(true)
                Text(timerInterval: startDate...endDate, countsDown: true)
                    .monospacedDigit()
            }
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.white.opacity(0.88))
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(Color.white.opacity(0.12), in: Capsule())
            .fixedSize(horizontal: true, vertical: false)
        }
    }

    private func navigationButton(_ title: String, icon: String, showBadge: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack(alignment: .topTrailing) {
                Image(systemName: icon)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(Color.white.opacity(0.10), in: Circle())
                if showBadge {
                    Circle()
                        .fill(Color(red: 0.96, green: 0.44, blue: 0.50))
                        .frame(width: 9, height: 9)
                        .overlay(Circle().stroke(Color.black.opacity(0.45), lineWidth: 1.5))
                        .offset(x: 1, y: -1)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .frame(width: 40, height: 40)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(showBadge
            ? (language == .tr ? "\(title), yeni hat bildirimi var" : "\(title), new line available")
            : title)
    }

    var body: some View {
        VStack(spacing: 9) {
            HStack(spacing: 8) {
                navigationButton(language == .tr ? "Ana menü" : "Main menu", icon: "chevron.left", showBadge: hasNewLineBadge, action: onHome)

                let headerPrimary = knowsSender ? senderName : storyTitle
                let headerSecondary: String? = knowsSender ? storyTitle : nil
                Button(action: onTapInfo) {
                    HStack(spacing: 9) {
                        Text(String(headerPrimary.prefix(1)))
                            .font(.system(size: 17, weight: .semibold, design: .serif).italic())
                            .foregroundStyle(.white.opacity(0.95))
                            .frame(width: 36, height: 36)
                            .background(
                                LinearGradient(
                                    colors: [palette.keyChosenTop, palette.keyChosenBottom],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                in: Circle()
                            )
                            .overlay(
                                Circle()
                                    .strokeBorder(.white.opacity(0.26), lineWidth: 0.9)
                            )
                            .accessibilityHidden(true)

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 4) {
                                Text(headerPrimary)
                                    .font(.system(size: 19, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.85)
                                    .accessibilityAddTraits(.isHeader)
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 10.5, weight: .bold))
                                    .foregroundStyle(.white.opacity(0.48))
                                    .accessibilityHidden(true)
                            }
                            if headerSecondary != nil || activeDelay != nil {
                                HStack(spacing: 5) {
                                    if let headerSecondary {
                                        Text(headerSecondary)
                                            .font(.system(size: 12.5, weight: .medium))
                                            .foregroundStyle(palette.windowSignal)
                                            .lineLimit(1)
                                    }
                                    countdown
                                }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(knowsSender ? "\(senderName), \(storyTitle)" : storyTitle)
                .accessibilityHint(language == .tr ? "Hat bilgilerini aç" : "Open line info")

                moodGauge
                    .padding(.trailing, 4)
            }

            stageProgress
        }
        .padding(.horizontal, 10)
        .padding(.top, 7)
        .padding(.bottom, 10)
        .shadow(color: .black.opacity(0.42), radius: 2.5, y: 1)
        .modifier(ChronoLiquidPlatter(palette: palette, reduceTransparency: reduceTransparency))
    }
}

private struct ChronoLiquidPlatter: ViewModifier {
    let palette: StoryPalette
    let reduceTransparency: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        if reduceTransparency {
            content
                .background(
                    LinearGradient(
                        colors: [palette.windowTop, palette.windowBottom],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    in: shape
                )
                .overlay(shape.strokeBorder(palette.windowBorder, lineWidth: 1))
                .shadow(color: .black.opacity(0.18), radius: 14, y: 5)
        } else if #available(iOS 26.0, *) {
            content
                .glassEffect(.regular.tint(palette.windowBottom.opacity(0.76)), in: shape)
                .overlay(shape.strokeBorder(.white.opacity(0.28), lineWidth: 0.8).allowsHitTesting(false))
                .shadow(color: .black.opacity(0.18), radius: 14, y: 5)
                .environment(\.colorScheme, .dark)
        } else {
            content
                .background(palette.windowBottom.opacity(0.78), in: shape)
                .background(.regularMaterial, in: shape)
                .overlay(
                    shape.strokeBorder(
                        LinearGradient(
                            colors: [.white.opacity(0.42), .white.opacity(0.12), .white.opacity(0.24)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.9
                    )
                    .allowsHitTesting(false)
                )
                .shadow(color: .black.opacity(0.20), radius: 14, y: 5)
                .environment(\.colorScheme, .dark)
        }
    }
}

struct SplitChronoEmblemView: View {
    let size: CGFloat
    let color: Color

    var body: some View {
        Canvas { context, canvasSize in
            let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
            let radius = min(canvasSize.width, canvasSize.height) * 0.39
            let lineW = max(1.6, size * 0.12)

            var bgRing = Path()
            bgRing.addEllipse(in: CGRect(
                x: center.x - radius,
                y: center.y - radius,
                width: radius * 2,
                height: radius * 2
            ))
            context.stroke(bgRing, with: .color(color.opacity(0.20)), lineWidth: lineW)

            var splitArc = Path()
            splitArc.addArc(
                center: center,
                radius: radius,
                startAngle: .degrees(-90),
                endAngle: .degrees(160),
                clockwise: false
            )
            context.stroke(splitArc, with: .color(color), style: StrokeStyle(lineWidth: lineW, lineCap: .round))

            var hands = Path()
            hands.move(to: CGPoint(x: center.x, y: center.y - radius * 0.55))
            hands.addLine(to: center)
            hands.addLine(to: CGPoint(x: center.x + radius * 0.42, y: center.y + radius * 0.25))
            context.stroke(hands, with: .color(color), style: StrokeStyle(lineWidth: max(1.4, lineW * 0.85), lineCap: .round, lineJoin: .round))
        }
        .frame(width: size, height: size)
    }
}

private struct StoryMoodGaugeView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let theme: StoryThemeID
    let palette: StoryPalette
    let metricLabel: String
    let integrityPercent: Int
    let language: AppLanguage
    var pulse = false
    var pulseColor: Color? = nil

    private var moodColor: Color {
        switch integrityPercent {
        case 80...:
            return !theme.isWarmTone
                ? Color(red: 0.49, green: 0.83, blue: 0.99)
                : Color(red: 0.53, green: 0.94, blue: 0.67)
        case 55..<80:
            return palette.windowSignal
        case 35..<55:
            return Color(red: 0.98, green: 0.75, blue: 0.14)
        default:
            return Color(red: 0.97, green: 0.44, blue: 0.44)
        }
    }

    private var statusWord: String {
        switch (integrityPercent, language) {
        case (80..., .tr): return "Çok İyi"
        case (80..., .en): return "Great"
        case (55..<80, .tr): return "İyi"
        case (55..<80, .en): return "Good"
        case (35..<55, .tr): return "Gergin"
        case (35..<55, .en): return "Tense"
        case (_, .tr): return "Kritik"
        case (_, .en): return "Critical"
        }
    }

    private var iconName: String {
        switch theme {
        case .warmRose: return "heart.fill"
        case .iceBlue: return "eye.fill"
        case .gildedBurgundy: return "sparkles"
        case .hospitalTeal: return "waveform.path.ecg"
        case .terminalEmerald: return "lock.shield.fill"
        }
    }

    private var gaugeFraction: CGFloat {
        CGFloat(max(8, min(100, integrityPercent))) / 100.0
    }

    var body: some View {
        HStack(spacing: 6) {
            ZStack {
                if pulse {
                    Circle()
                        .fill((pulseColor ?? moodColor).opacity(0.30))
                        .frame(width: 34, height: 34)
                        .blur(radius: 4)
                        .transition(.opacity)
                }
                Circle()
                    .stroke(Color.white.opacity(0.16), lineWidth: 2.8)
                Circle()
                    .trim(from: 0, to: gaugeFraction)
                    .stroke(moodColor, style: StrokeStyle(lineWidth: 2.8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Image(systemName: iconName)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(moodColor)
            }
            .frame(width: 28, height: 28)

            Text(statusWord)
                .font(.caption.weight(.bold))
                .foregroundStyle(moodColor)
                .fixedSize(horizontal: true, vertical: false)
        }
        .scaleEffect(pulse ? 1.10 : 1.0)
        .animation(reduceMotion ? nil : .spring(response: 0.30, dampingFraction: 0.58), value: pulse)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: integrityPercent)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(metricLabel), \(statusWord)")
    }
}

struct LineInfoSheetView: View {
    @Bindable var engine: StoryEngine
    let isMuted: Bool
    let onToggleMute: () -> Void
    let onReset: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var confirmReset = false
    @State private var contentHeight: CGFloat = 436

    var body: some View {
        let story = engine.activeStory
        let lang = engine.language
        let tr = lang == .tr
        let pal = StoryPalette.palette(for: story.theme, isNight: true)
        let sender = story.senderName.text(for: lang)
        let titleText = story.title.text(for: lang)
        let knowsSender = engine.hasPlayerReplied
        let infoPrimary = knowsSender ? sender : titleText
        let stageIdx = max(0, min(story.stageLabels.count - 1, engine.activeStageIndex - 1))
        let stageName = story.stageLabels.indices.contains(stageIdx)
            ? story.stageLabels[stageIdx].text(for: lang) : ""
        let subtitleLine: String? = knowsSender
            ? ((!stageName.isEmpty && stageName != titleText) ? "\(titleText) · \(stageName)" : titleText)
            : ((!stageName.isEmpty && stageName != titleText) ? stageName : nil)
        let sortedEndings = story.endings.keys.sorted()
        let surface = Color(red: 0.08, green: 0.11, blue: 0.15)
        let cardFill = Color.white.opacity(0.07)

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    // Header Card
                    HStack(spacing: 14) {
                        Text(String(infoPrimary.prefix(1)))
                            .font(.system(size: 28, weight: .semibold, design: .serif).italic())
                            .foregroundStyle(.white)
                            .frame(width: 56, height: 56)
                            .background(
                                LinearGradient(
                                    colors: [pal.keyChosenTop, pal.keyChosenBottom],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                in: Circle()
                            )
                            .overlay(
                                Circle()
                                    .strokeBorder(.white.opacity(0.26), lineWidth: 1)
                            )

                        VStack(alignment: .leading, spacing: 3) {
                            Text(infoPrimary)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(.white)
                            if let subtitleLine {
                                Text(subtitleLine)
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(pal.windowSignal)
                            }
                        }
                        Spacer(minLength: 8)
                        StoryMoodGaugeView(
                            theme: story.theme,
                            palette: pal,
                            metricLabel: story.metricLabel.text(for: lang),
                            integrityPercent: engine.integrityPercent,
                            language: lang
                        )
                    }
                    .padding(14)
                    .background(pal.windowTop.opacity(0.65), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(pal.windowSignal.opacity(0.32), lineWidth: 1)
                    )

                    // Synopsis Bubble
                    VStack(alignment: .leading, spacing: 6) {
                        Text(tr ? "KONU" : "STORY")
                            .font(AppTypography.telemetry(size: 11).weight(.semibold))
                            .foregroundStyle(pal.windowSignal)

                        Text(story.synopsis.text(for: lang))
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.88))
                            .lineSpacing(3.5)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(cardFill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(.white.opacity(0.14), lineWidth: 1))

                    // Endings Collection
                    if !sortedEndings.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(tr
                                ? "SONLAR · \(engine.unlockedEndings.count)/\(sortedEndings.count)"
                                : "ENDINGS · \(engine.unlockedEndings.count)/\(sortedEndings.count)")
                                .font(AppTypography.telemetry(size: 11).weight(.semibold))
                                .foregroundStyle(pal.windowSignal)

                            ForEach(sortedEndings, id: \.self) { eid in
                                let unlocked = engine.unlockedEndings.contains(eid)
                                let meta = story.endings[eid]
                                HStack(spacing: 8) {
                                    Image(systemName: unlocked ? "checkmark.circle.fill" : "lock.fill")
                                        .font(.caption)
                                        .foregroundStyle(unlocked ? pal.windowSignal : .white.opacity(0.40))
                                    Text(unlocked ? (meta?.badge.text(for: lang) ?? eid) : (tr ? "Kilitli Son" : "Locked Ending"))
                                        .font(.caption.weight(unlocked ? .semibold : .regular))
                                        .foregroundStyle(unlocked ? .white : .white.opacity(0.55))
                                    Spacer(minLength: 0)
                                }
                            }
                        }
                        .padding(14)
                        .background(cardFill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(.white.opacity(0.14), lineWidth: 1))
                    }

                    // Quick Actions
                    HStack(spacing: 10) {
                        Button(action: onToggleMute) {
                            Label(
                                isMuted
                                    ? (tr ? "Sesi Aç" : "Unmute")
                                    : (tr ? "Sessize Al" : "Mute"),
                                systemImage: isMuted ? "bell.fill" : "bell.slash.fill"
                            )
                            .font(AppTypography.action(size: 13.5))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.white.opacity(0.20), lineWidth: 1))
                        }
                        .buttonStyle(LiquidSpringButtonStyle())

                        Button {
                            confirmReset = true
                        } label: {
                            Label(tr ? "Sıfırla" : "Reset", systemImage: "arrow.counterclockwise")
                                .font(AppTypography.action(size: 13.5))
                                .foregroundStyle(Color(red: 1.0, green: 0.72, blue: 0.72))
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .background(Color(red: 0.55, green: 0.14, blue: 0.18).opacity(0.45), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color(red: 0.94, green: 0.44, blue: 0.46).opacity(0.42), lineWidth: 1))
                        }
                        .buttonStyle(LiquidSpringButtonStyle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 20)
                .background(
                    GeometryReader { proxy in
                        Color.clear.preference(key: LineInfoSheetHeightKey.self, value: proxy.size.height)
                    }
                )
            }
            .scrollBounceBehavior(.basedOnSize)
            .onPreferenceChange(LineInfoSheetHeightKey.self) { height in
                if height > 100, abs(height - contentHeight) > 1 {
                    contentHeight = height
                }
            }
            .background(surface.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(tr ? "Hat Kartı" : "Line Info")
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(.white)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button(tr ? "Kapat" : "Close") { dismiss() }
                        .foregroundStyle(pal.windowSignal)
                }
            }
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.height(min(max(340, contentHeight + 68), 720)), .large])
        .presentationDragIndicator(.visible)
        .confirmationDialog(
            tr ? "Hikâyeyi sıfırla?" : "Reset story?",
            isPresented: $confirmReset,
            titleVisibility: .visible
        ) {
            Button(tr ? "Sıfırla" : "Reset", role: .destructive) {
                onReset()
            }
            Button(tr ? "Vazgeç" : "Cancel", role: .cancel) {}
        } message: {
            Text(tr
                ? "Bu sohbetteki ilerlemen silinecek ve hikâye baştan başlayacak."
                : "Your progress in this chat will be cleared and the story will start over.")
        }
    }
}

private struct LineInfoSheetHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

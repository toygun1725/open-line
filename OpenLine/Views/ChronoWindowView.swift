import SwiftUI

struct ChronoWindowView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    let palette: StoryPalette
    let theme: StoryThemeID
    let language: AppLanguage
    let storyTitle: String
    let metricLabel: String
    let stageLabels: [String]
    let signalCode: String
    let currentStage: Int
    let integrityPercent: Int
    let activeDelay: ScheduledEvent?
    let onHome: () -> Void
    let onTapSettings: () -> Void

    private var accentColor: Color {
        integrityPercent < 35 ? Color(red: 0.97, green: 0.44, blue: 0.44) : palette.windowSignal
    }

    private var moodColor: Color {
        switch integrityPercent {
        case 80...:
            return theme == .iceBlue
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
        case (55..., .tr): return "İyi"
        case (55..., .en): return "Good"
        case (35..., .tr): return "Gergin"
        case (35..., .en): return "Tense"
        case (_, .tr): return "Kritik"
        case (_, .en): return "Critical"
        }
    }

    private var gaugeFraction: CGFloat {
        CGFloat(max(8, min(100, integrityPercent))) / 100.0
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
        HStack(spacing: 6) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.16), lineWidth: 2.8)
                Circle()
                    .trim(from: 0, to: gaugeFraction)
                    .stroke(moodColor, style: StrokeStyle(lineWidth: 2.8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Image(systemName: theme == .iceBlue ? "thermometer.medium" : "sparkles")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(moodColor)
            }
            .frame(width: 28, height: 28)

            Text(statusWord)
                .font(.caption.weight(.bold))
                .foregroundStyle(moodColor)
                .fixedSize(horizontal: true, vertical: false)
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: integrityPercent)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(metricLabel), \(statusWord)")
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

    private func navigationButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 32, height: 32)
                .background(Color.white.opacity(0.10), in: Circle())
                .frame(width: 40, height: 40)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }

    var body: some View {
        VStack(spacing: 9) {
            HStack(spacing: 8) {
                navigationButton(language == .tr ? "Ana menü" : "Main menu", icon: "chevron.left", action: onHome)

                VStack(alignment: .leading, spacing: 3) {
                    Text(storyTitle)
                        .font(.system(.title3, design: .serif).weight(.semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .accessibilityAddTraits(.isHeader)
                    countdown
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                moodGauge

                navigationButton(language == .tr ? "Ayarlar" : "Settings", icon: "gearshape", action: onTapSettings)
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

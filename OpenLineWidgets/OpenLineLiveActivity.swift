import ActivityKit
import SwiftUI
import WidgetKit

private struct WidgetStoryPalette {
    let platterTint: Color
    let ink: Color
    let mutedInk: Color
    let accent: Color
    let pillBg: Color
    let track: Color
    let porcelain: Color
    let diAccent: Color
    let critCrimson: Color

    static func resolve(_ themeID: String) -> WidgetStoryPalette {
        switch themeID {
        case "warm_rose":
            return WidgetStoryPalette(
                platterTint: Color(red: 0.220, green: 0.125, blue: 0.184), // #38202F
                ink: Color(red: 1.000, green: 0.973, blue: 0.957),         // #FFF8F4
                mutedInk: Color(red: 0.890, green: 0.804, blue: 0.824),    // #E3CDD2
                accent: Color(red: 0.941, green: 0.706, blue: 0.733),      // #F0B4BB
                pillBg: Color(red: 0.329, green: 0.208, blue: 0.275),      // #543546
                track: Color(red: 0.408, green: 0.298, blue: 0.353),       // #684C5A
                porcelain: Color(red: 1.000, green: 0.973, blue: 0.957),
                diAccent: Color(red: 0.992, green: 0.643, blue: 0.686),    // #FDA4AF
                critCrimson: Color(red: 1.000, green: 0.690, blue: 0.659)
            )
        case "gilded_burgundy":
            return WidgetStoryPalette(
                platterTint: Color(red: 0.235, green: 0.110, blue: 0.141),
                ink: Color(red: 1.000, green: 0.976, blue: 0.945),
                mutedInk: Color(red: 0.894, green: 0.835, blue: 0.788),
                accent: Color(red: 0.941, green: 0.808, blue: 0.588),
                pillBg: Color(red: 0.345, green: 0.173, blue: 0.212),
                track: Color(red: 0.431, green: 0.259, blue: 0.286),
                porcelain: Color(red: 1.000, green: 0.976, blue: 0.945),
                diAccent: Color(red: 0.969, green: 0.839, blue: 0.616),
                critCrimson: Color(red: 1.000, green: 0.690, blue: 0.659)
            )
        case "hospital_teal":
            return WidgetStoryPalette(
                platterTint: Color(red: 0.082, green: 0.212, blue: 0.227),
                ink: Color(red: 0.953, green: 0.996, blue: 0.992),
                mutedInk: Color(red: 0.788, green: 0.894, blue: 0.886),
                accent: Color(red: 0.510, green: 0.890, blue: 0.835),
                pillBg: Color(red: 0.145, green: 0.322, blue: 0.337),
                track: Color(red: 0.224, green: 0.408, blue: 0.420),
                porcelain: Color(red: 0.953, green: 0.996, blue: 0.992),
                diAccent: Color(red: 0.494, green: 0.890, blue: 0.835),
                critCrimson: Color(red: 1.000, green: 0.690, blue: 0.659)
            )
        case "terminal_emerald":
            return WidgetStoryPalette(
                platterTint: Color(red: 0.078, green: 0.173, blue: 0.129),
                ink: Color(red: 0.953, green: 0.996, blue: 0.973),
                mutedInk: Color(red: 0.784, green: 0.894, blue: 0.831),
                accent: Color(red: 0.431, green: 0.906, blue: 0.647),
                pillBg: Color(red: 0.141, green: 0.282, blue: 0.212),
                track: Color(red: 0.216, green: 0.369, blue: 0.294),
                porcelain: Color(red: 0.953, green: 0.996, blue: 0.973),
                diAccent: Color(red: 0.431, green: 0.906, blue: 0.647),
                critCrimson: Color(red: 1.000, green: 0.690, blue: 0.659)
            )
        default: // "ice_blue"
            return WidgetStoryPalette(
                platterTint: Color(red: 0.086, green: 0.169, blue: 0.239), // #162B3D
                ink: Color(red: 0.969, green: 0.988, blue: 1.000),
                mutedInk: Color(red: 0.765, green: 0.843, blue: 0.902),    // #C3D7E6
                accent: Color(red: 0.608, green: 0.796, blue: 0.906),      // #9BCBE7
                pillBg: Color(red: 0.165, green: 0.282, blue: 0.373),      // #2A485F
                track: Color(red: 0.247, green: 0.361, blue: 0.451),       // #3F5C73
                porcelain: Color(red: 0.969, green: 0.984, blue: 1.000),
                diAccent: Color(red: 0.490, green: 0.827, blue: 0.988),    // #7DD3FC
                critCrimson: Color(red: 1.000, green: 0.690, blue: 0.659)
            )
        }
    }
}

private func resolvedSymbol(for iconName: String) -> String {
    iconName.isEmpty ? "waveform" : iconName
}

struct OpenLineLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: OpenLineActivityAttributes.self) { context in
            let pal = WidgetStoryPalette.resolve(context.state.themeID)
            LockScreenLiveActivityView(state: context.state, isStale: context.isStale, palette: pal)
                .widgetURL(context.attributes.url)
                .activitySystemActionForegroundColor(pal.accent)
        } dynamicIsland: { context in
            let pal = WidgetStoryPalette.resolve(context.state.themeID)
            let critColor = Color(red: 0.973, green: 0.443, blue: 0.443)
            let accent = context.state.integrityPercent < 30 ? critColor : pal.diAccent
            let symbol = resolvedSymbol(for: context.state.iconName)
            let safeStart = min(context.state.startDate, context.state.endDate)
            let safeEnd = max(context.state.startDate, context.state.endDate)
            let subtitle = context.state.senderName

            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(pal.pillBg)
                                .frame(width: 28, height: 28)
                            Image(systemName: symbol)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(accent)
                        }
                        VStack(alignment: .leading, spacing: 1) {
                            Text(context.state.brandTitle)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            if !subtitle.isEmpty {
                                Text(subtitle)
                                    .font(.caption2.weight(.medium))
                                    .foregroundStyle(pal.mutedInk)
                                    .lineLimit(1)
                            }
                        }
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if context.isStale {
                        Text(context.state.readyShortTitle)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(pal.platterTint)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(accent))
                    } else {
                        Text(timerInterval: safeStart...safeEnd, countsDown: true)
                            .font(.subheadline.monospacedDigit().weight(.bold))
                            .foregroundStyle(accent)
                            .multilineTextAlignment(.trailing)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .frame(width: 72, alignment: .trailing)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(context.isStale ? context.state.readyTitle : context.state.statusBody)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.white)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)

                        UberStageProgressBar(
                            currentStage: context.state.currentStage,
                            totalStages: context.state.totalStages,
                            isReady: context.isStale,
                            startDate: safeStart,
                            endDate: safeEnd,
                            activeColor: accent,
                            trackColor: accent.opacity(0.16),
                            barHeight: 5
                        )

                        if !context.state.stageLabels.isEmpty {
                            HStack(spacing: 6) {
                                ForEach(Array(context.state.stageLabels.enumerated()), id: \.offset) { idx, label in
                                    let step = idx + 1
                                    Text(label)
                                        .font(.system(size: 10, weight: step == context.state.currentStage ? .semibold : .regular))
                                        .foregroundStyle(step <= context.state.currentStage ? .white : pal.mutedInk.opacity(0.8))
                                        .frame(maxWidth: .infinity)
                                        .lineLimit(1)
                                }
                            }
                        }
                    }
                    .padding(.top, 2)
                }
            } compactLeading: {
                HStack(spacing: 5) {
                    Image(systemName: symbol)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(accent)
                    Text("\(context.state.currentStage)/\(max(1, context.state.totalStages))")
                        .font(.caption2.monospacedDigit().weight(.semibold))
                        .foregroundStyle(Color(red: 0.86, green: 0.88, blue: 0.91))
                }
            } compactTrailing: {
                if context.isStale {
                    Text(context.state.readyShortTitle)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(accent)
                } else {
                    Text(timerInterval: safeStart...safeEnd, countsDown: true)
                        .font(.caption2.monospacedDigit().weight(.semibold))
                        .foregroundStyle(accent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 54, alignment: .trailing)
                }
            } minimal: {
                if context.isStale {
                    Image(systemName: "envelope.badge.fill")
                        .font(.caption2)
                        .foregroundStyle(accent)
                } else {
                    ProgressView(timerInterval: safeStart...safeEnd, countsDown: false) {
                        EmptyView()
                    } currentValueLabel: {
                        Image(systemName: symbol)
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(accent)
                    }
                    .progressViewStyle(.circular)
                    .tint(accent)
                }
            }
            .widgetURL(context.attributes.url)
        }
    }
}

private struct LockScreenLiveActivityView: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    let state: OpenLineActivityAttributes.ContentState
    let isStale: Bool
    let palette: WidgetStoryPalette

    private var activeTint: Color {
        state.integrityPercent < 30 ? palette.critCrimson : palette.accent
    }

    private var fallbackStatusWord: String {
        switch state.integrityPercent {
        case 80...: return "Çok İyi"
        case 55...: return "İyi"
        case 35...: return "Gergin"
        default: return "Kritik"
        }
    }

    private var resolvedStatusWord: String {
        state.statusWord.isEmpty ? fallbackStatusWord : state.statusWord
    }

    var body: some View {
        let symbol = resolvedSymbol(for: state.iconName)
        let safeStart = min(state.startDate, state.endDate)
        let safeEnd = max(state.startDate, state.endDate)
        let headerMeta = [
            state.senderName,
            "\(state.metricLabel): \(resolvedStatusWord)",
        ].filter { !$0.isEmpty }.joined(separator: " · ")

        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 10) {
                ZStack {
                    Circle()
                        .fill(palette.pillBg)
                        .frame(width: 30, height: 30)
                    Image(systemName: symbol)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(activeTint)
                }

                VStack(alignment: .leading, spacing: 1) {
                    Text(state.brandTitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.ink)
                        .lineLimit(1)

                    if !headerMeta.isEmpty {
                        Text(headerMeta)
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(palette.mutedInk)
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if isStale {
                    Text(state.readyShortTitle)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(palette.platterTint)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(activeTint))
                } else {
                    VStack(alignment: .trailing, spacing: 1) {
                        if !state.shortTitle.isEmpty {
                            Text(state.shortTitle)
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(palette.mutedInk)
                                .lineLimit(1)
                        }
                        Text(timerInterval: safeStart...safeEnd, countsDown: true)
                            .font(.title3.monospacedDigit().weight(.bold))
                            .foregroundStyle(activeTint)
                            .multilineTextAlignment(.trailing)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(width: 96, alignment: .trailing)
                }
            }

            Text(isStale ? state.readyTitle : state.statusBody)
                .font(.headline.weight(.semibold))
                .foregroundStyle(palette.ink)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 6) {
                UberStageProgressBar(
                    currentStage: state.currentStage,
                    totalStages: state.totalStages,
                    isReady: isStale,
                    startDate: safeStart,
                    endDate: safeEnd,
                    activeColor: activeTint,
                    trackColor: activeTint.opacity(0.14),
                    barHeight: 7
                )

                HStack(spacing: 8) {
                    ForEach(Array(state.stageLabels.enumerated()), id: \.offset) { idx, label in
                        let step = idx + 1
                        Text(label)
                            .font(.caption2.weight(step == state.currentStage ? .semibold : .regular))
                            .foregroundStyle(step <= state.currentStage ? palette.ink : palette.mutedInk)
                            .frame(maxWidth: .infinity)
                            .lineLimit(1)
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .activityBackgroundTint(palette.platterTint.opacity(reduceTransparency ? 1 : (isLuminanceReduced ? 0.56 : 0.78)))
    }
}

private struct UberStageProgressBar: View {
    let currentStage: Int
    let totalStages: Int
    let isReady: Bool
    let startDate: Date
    let endDate: Date
    let activeColor: Color
    let trackColor: Color
    let barHeight: CGFloat

    var body: some View {
        HStack(spacing: 8) {
            ForEach(1...max(1, totalStages), id: \.self) { step in
                if step < currentStage || (step == currentStage && isReady) {
                    Capsule()
                        .fill(activeColor)
                        .frame(height: barHeight)
                } else if step == currentStage && startDate < endDate {
                    ProgressView(timerInterval: startDate...endDate, countsDown: false) {
                        EmptyView()
                    } currentValueLabel: {
                        EmptyView()
                    }
                    .progressViewStyle(.linear)
                    .tint(activeColor)
                    .background(trackColor)
                    .frame(height: barHeight)
                    .clipShape(Capsule())
                } else if step == currentStage {
                    Capsule()
                        .fill(activeColor.opacity(0.65))
                        .frame(height: barHeight)
                } else {
                    Capsule()
                        .fill(trackColor)
                        .frame(height: barHeight)
                }
            }
        }
    }
}

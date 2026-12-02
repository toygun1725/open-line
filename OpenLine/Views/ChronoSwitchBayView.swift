import SwiftUI

struct ChronoSwitchBayView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .body) private var scaledBody: CGFloat = 16
    let options: [ChoiceOption]
    let choiceKind: String
    let chosenIndex: Int?
    let language: AppLanguage
    let replyFontStyle: ReplyFontStyle
    let palette: StoryPalette
    var baseTextSize: CGFloat = 16
    var sentAt: Date? = nil
    let onSelect: (Int) -> Void

    private var resolvedTextSize: CGFloat {
        baseTextSize * (scaledBody / 16.0)
    }

    var body: some View {
        Group {
            if let chosenIndex, options.indices.contains(chosenIndex) {
                SentReplyBubbleView(
                    chosenLabel: options[chosenIndex].label.text(for: language),
                    replyFontStyle: replyFontStyle,
                    textSize: resolvedTextSize,
                    palette: palette,
                    sentAt: sentAt
                )
            } else if typeSize.isAccessibilitySize {
                VStack(spacing: 8) {
                    ForEach(Array(options.enumerated()), id: \.element.id) { index, option in
                        ChronoKeyButton(
                            label: option.label.text(for: language),
                            isMemoryInject: choiceKind == "memory_inject",
                            replyFontStyle: replyFontStyle,
                            textSize: resolvedTextSize,
                            palette: palette,
                            action: { onSelect(index) }
                        )
                    }
                }
            } else {
                HStack(spacing: 8) {
                    ForEach(Array(options.enumerated()), id: \.element.id) { index, option in
                        ChronoKeyButton(
                            label: option.label.text(for: language),
                            isMemoryInject: choiceKind == "memory_inject",
                            replyFontStyle: replyFontStyle,
                            textSize: resolvedTextSize,
                            palette: palette,
                            action: { onSelect(index) }
                        )
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 6)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: chosenIndex)
    }
}

private struct SentReplyBubbleView: View {
    let chosenLabel: String
    let replyFontStyle: ReplyFontStyle
    let textSize: CGFloat
    let palette: StoryPalette
    let sentAt: Date?

    var body: some View {
        let shape = UnevenRoundedRectangle(
            topLeadingRadius: palette.bubbleOuterRadius,
            bottomLeadingRadius: palette.bubbleOuterRadius,
            bottomTrailingRadius: palette.bubbleInnerRadius,
            topTrailingRadius: palette.bubbleOuterRadius,
            style: .continuous
        )
        HStack(spacing: 0) {
            Spacer(minLength: 48)
            VStack(alignment: .trailing, spacing: 3) {
                Text(chosenLabel)
                    .font(AppTypography.reply(style: replyFontStyle, size: textSize))
                    .foregroundStyle(palette.keyChosenText)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)

                HStack(spacing: 4) {
                    if let sentAt {
                        Text(sentAt, format: .dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
                            .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                            .monospacedDigit()
                    }
                    Text("✓✓")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(-2.5)
                        .accessibilityHidden(true)
                }
                .foregroundStyle(palette.keyChosenText.opacity(0.68))
            }
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 14)
            .padding(.top, 9)
            .padding(.bottom, 7)
            .background(
                shape
                    .fill(
                        LinearGradient(
                            colors: [palette.keyChosenTop, palette.keyChosenBottom],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: Color.black.opacity(0.08), radius: 3, y: 1.5)
            )
            .accessibilityAddTraits(.isSelected)
        }
    }
}

private struct ChronoKeyButton: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    let label: String
    let isMemoryInject: Bool
    let replyFontStyle: ReplyFontStyle
    let textSize: CGFloat
    let palette: StoryPalette
    let action: () -> Void

    var body: some View {
        let outline = RoundedRectangle(cornerRadius: 16, style: .continuous)
        Button(action: action) {
            Text(label)
                .font(AppTypography.reply(style: replyFontStyle, size: textSize))
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.center)
                .foregroundStyle(palette.inkPrimary)
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                .frame(minHeight: 68)
                .background {
                    if reduceTransparency {
                        outline.fill(
                            LinearGradient(
                                colors: [palette.keyWhiteTop, palette.keyWhiteBottom],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    } else {
                        ZStack {
                            outline.fill(.thinMaterial)
                            outline.fill(
                                LinearGradient(
                                    colors: [palette.keyWhiteTop.opacity(0.78), palette.keyWhiteBottom.opacity(0.70)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        }
                    }
                }
                .overlay(
                    outline.strokeBorder(
                        LinearGradient(
                            colors: [.white.opacity(0.42), palette.accent.opacity(0.36)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        style: StrokeStyle(lineWidth: 1.0, dash: isMemoryInject ? [4, 2] : [])
                    )
                )
                .shadow(color: Color.black.opacity(0.18), radius: 7, y: 3.5)
                .contentShape(outline)
        }
        .buttonStyle(LiquidSpringButtonStyle())
    }
}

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
                    palette: palette
                )
            } else {
                let layout = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(spacing: 8))
                    : AnyLayout(HStackLayout(alignment: .top, spacing: 8))
                layout {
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
            Text(chosenLabel)
                .font(AppTypography.reply(style: replyFontStyle, size: textSize))
                .foregroundStyle(palette.keyChosenText)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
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
    let label: String
    let isMemoryInject: Bool
    let replyFontStyle: ReplyFontStyle
    let textSize: CGFloat
    let palette: StoryPalette
    let action: () -> Void

    var body: some View {
        let outline = RoundedRectangle(cornerRadius: 14, style: .continuous)
        Button(action: action) {
            Text(label)
                .font(AppTypography.reply(style: replyFontStyle, size: textSize))
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, alignment: .center)
                .foregroundStyle(palette.inkPrimary)
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, minHeight: 68, alignment: .center)
                .background(
                    LinearGradient(
                        colors: [palette.keyWhiteTop, palette.keyWhiteBottom],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    in: outline
                )
                .overlay(
                    outline.strokeBorder(
                        palette.accent.opacity(0.92),
                        style: StrokeStyle(lineWidth: 1.25, dash: isMemoryInject ? [4, 2] : [])
                    )
                )
                .shadow(color: Color.black.opacity(0.18), radius: 5, y: 2.5)
                .contentShape(outline)
        }
        .buttonStyle(TactileKeyPressStyle())
    }
}

private struct TactileKeyPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .offset(y: configuration.isPressed && !reduceMotion ? 2 : 0)
            .opacity(configuration.isPressed ? 0.78 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.08), value: configuration.isPressed)
    }
}

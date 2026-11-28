import SwiftUI

struct ChronoSwitchBayView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    let options: [ChoiceOption]
    let choiceKind: String
    let chosenIndex: Int?
    let language: AppLanguage
    let replyFontStyle: ReplyFontStyle
    let palette: StoryPalette
    let onSelect: (Int) -> Void

    var body: some View {
        Group {
            if let chosenIndex, options.indices.contains(chosenIndex) {
                SentReplyBubbleView(
                    chosenLabel: options[chosenIndex].label.text(for: language),
                    otherLabel: options.enumerated().first(where: { $0.offset != chosenIndex })?.element.label.text(for: language),
                    language: language,
                    replyFontStyle: replyFontStyle,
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
    let otherLabel: String?
    let language: AppLanguage
    let replyFontStyle: ReplyFontStyle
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
            VStack(alignment: .trailing, spacing: 4) {
                Text(chosenLabel)
                    .font(AppTypography.reply(style: replyFontStyle))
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

                if let otherLabel {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.turn.down.right")
                            .font(.caption2)
                            .accessibilityHidden(true)
                        Text((language == .tr ? "Diğer seçenek: " : "Other option: ") + otherLabel)
                            .font(.caption2)
                            .lineLimit(1)
                    }
                    .foregroundStyle(palette.inkTelemetry.opacity(0.75))
                }
            }
        }
    }
}

private struct ChronoKeyButton: View {
    let label: String
    let isMemoryInject: Bool
    let replyFontStyle: ReplyFontStyle
    let palette: StoryPalette
    let action: () -> Void

    var body: some View {
        let outline = RoundedRectangle(cornerRadius: 12, style: .continuous)
        Button(action: action) {
            Text(label)
                .font(AppTypography.reply(style: replyFontStyle))
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .foregroundStyle(palette.inkPrimary)
                .padding(.horizontal, 11)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, minHeight: 48)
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
                        palette.accent,
                        style: StrokeStyle(lineWidth: 1, dash: isMemoryInject ? [4, 2] : [])
                    )
                )
                .shadow(color: Color.black.opacity(0.06), radius: 3, y: 1.5)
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

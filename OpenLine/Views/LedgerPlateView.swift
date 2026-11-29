import SwiftUI

enum MessageGroupPosition {
    case single
    case first
    case middle
    case last
}

struct LedgerPlateView: View {
    @ScaledMetric(relativeTo: .body) private var textSize: CGFloat = 16
    let text: String
    let fontStyle: AppFontStyle
    let palette: StoryPalette
    let isActiveNewest: Bool
    let glitchLevel: Int
    let integrity: Int
    var groupPosition: MessageGroupPosition = .single
    var timestamp: Date? = nil
    var baseTextSize: CGFloat = 16

    private var resolvedTextSize: CGFloat {
        baseTextSize * (textSize / 16.0)
    }

    private var bubbleShape: UnevenRoundedRectangle {
        let outer = palette.bubbleOuterRadius
        let inner = palette.bubbleInnerRadius
        switch groupPosition {
        case .single, .first:
            return UnevenRoundedRectangle(
                topLeadingRadius: outer,
                bottomLeadingRadius: inner,
                bottomTrailingRadius: outer,
                topTrailingRadius: outer,
                style: .continuous
            )
        case .middle:
            return UnevenRoundedRectangle(
                topLeadingRadius: inner,
                bottomLeadingRadius: inner,
                bottomTrailingRadius: outer,
                topTrailingRadius: outer,
                style: .continuous
            )
        case .last:
            return UnevenRoundedRectangle(
                topLeadingRadius: inner,
                bottomLeadingRadius: outer,
                bottomTrailingRadius: outer,
                topTrailingRadius: outer,
                style: .continuous
            )
        }
    }

    var body: some View {
        let shouldErode = isActiveNewest && (glitchLevel >= 2 || (palette.allowsIntegrityErosion && integrity < 36))
        let shape = bubbleShape

        HStack(spacing: 0) {
            VStack(alignment: .trailing, spacing: 4) {
                Group {
                    if shouldErode {
                        Text(erodedAttributedString)
                            .font(AppTypography.narrative(style: fontStyle, size: resolvedTextSize, medium: isActiveNewest))
                    } else {
                        Text(text)
                            .font(AppTypography.narrative(style: fontStyle, size: resolvedTextSize, medium: isActiveNewest))
                            .foregroundStyle(isActiveNewest ? palette.inkPrimary : palette.inkHistory)
                    }
                }
                .lineSpacing(5)
                .multilineTextAlignment(.leading)
                .frame(minWidth: 44, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)

                if let timestamp {
                    Text(timestamp, style: .time)
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(palette.inkTelemetry.opacity(0.75))
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(
                shape
                    .fill(
                        LinearGradient(
                            colors: [palette.plateTop, palette.plateBottom],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        shape.strokeBorder(
                            isActiveNewest
                                ? (integrity < 30 && palette.allowsIntegrityErosion ? palette.criticalCrimson : palette.plateBorder)
                                : palette.plateBorder,
                            lineWidth: 1
                        )
                    )
                    .shadow(color: Color.black.opacity(0.05), radius: 2, y: 2)
            )

            Spacer(minLength: 48)
        }
    }

    private var erodedAttributedString: AttributedString {
        let severity = max(Double(glitchLevel) * 0.25, Double(max(0, 36 - integrity)) / 24.0)
        let clampedSeverity = min(1.0, severity)
        let chars = Array(text)
        let keepCount = max(18, Int(Double(chars.count) * (1.0 - clampedSeverity * 0.35)))
        var result = AttributedString()

        for (idx, ch) in chars.prefix(keepCount).enumerated() {
            var segment = AttributedString(String(ch))
            let hash = Double((idx * 41 + integrity * 19) % 100) / 100.0
            if hash < clampedSeverity * 0.65 && ch != " " {
                let opacity = max(0.14, 1.0 - clampedSeverity * (0.45 + hash * 0.50))
                segment.foregroundColor = palette.inkPrimary.opacity(opacity)
            } else {
                segment.foregroundColor = palette.inkPrimary
            }
            result.append(segment)
        }

        if keepCount < chars.count {
            var tail = AttributedString("—")
            tail.foregroundColor = integrity < 30 ? palette.criticalCrimson : palette.inkTelemetry
            result.append(tail)
        }
        return result
    }
}

struct TelemetryDividerView: View {
    let text: String
    let severity: StoryItem.SystemItem.Severity
    let palette: StoryPalette
    var usesEditorialStyle: Bool = false

    private var textColor: Color {
        switch severity {
        case .critical: return palette.criticalCrimson
        case .warning: return palette.inkPrimary
        case .info, .success: return palette.inkTelemetry
        }
    }

    private var dividerFont: Font {
        if usesEditorialStyle && severity == .info {
            return .system(size: 12.5, design: .serif).italic()
        }
        return AppTypography.telemetry(size: 12).weight(severity == .critical ? .semibold : .regular)
    }

    var body: some View {
        HStack(spacing: 8) {
            Rectangle()
                .fill(palette.ruleHairline)
                .frame(height: 1)

            Text(text)
                .font(dividerFont)
                .foregroundStyle(textColor)
                .multilineTextAlignment(.center)
                .layoutPriority(1)

            Rectangle()
                .fill(palette.ruleHairline)
                .frame(height: 1)
        }
        .padding(.vertical, 4)
    }
}

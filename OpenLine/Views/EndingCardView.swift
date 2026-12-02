import SwiftUI

struct EndingCardView: View {
    let badgeLabel: String
    let isNegative: Bool
    let title: String
    let summary: String
    let currentEndingID: String
    let allEndings: [String: StoryEndingMeta]
    let unlockedEndings: Set<String>
    let language: AppLanguage
    let fontStyle: AppFontStyle
    let palette: StoryPalette
    let isPaid: Bool
    let isWatchingAd: Bool
    var priceDisplay: String = "$4.99"
    var onOpenPaywall: () -> Void = {}
    let onHome: () -> Void
    let onRestart: () -> Void

    var body: some View {
        let tr = language == .tr
        let accent = isNegative ? palette.criticalCrimson : palette.accent
        let discovered = unlockedEndings.union([currentEndingID])
        let sortedIDs = allEndings.keys.sorted()
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(badgeLabel)
                    .font(AppTypography.telemetry(size: 11.5).weight(.semibold))
                    .foregroundStyle(palette.keyChosenText)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(accent, in: Capsule())

                Spacer()

                Text(tr ? "HAT SONLANDI" : "LINE ENDED")
                    .font(AppTypography.telemetry(size: 11))
                    .foregroundStyle(palette.inkTelemetry)
            }

            Text(title)
                .font(.system(.title3, design: .serif).weight(.semibold))
                .foregroundStyle(palette.inkPrimary)

            Text(summary)
                .font(AppTypography.narrative(style: fontStyle, size: 14.5))
                .foregroundStyle(palette.inkHistory)
                .lineSpacing(4)

            if !sortedIDs.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text(tr ? "KEŞFEDİLEN SONLAR · \(discovered.count)/\(sortedIDs.count)" : "ENDINGS DISCOVERED · \(discovered.count)/\(sortedIDs.count)")
                        .font(AppTypography.telemetry(size: 11).weight(.semibold))
                        .foregroundStyle(palette.inkTelemetry)

                    ForEach(sortedIDs, id: \.self) { endingID in
                        let isUnlocked = discovered.contains(endingID)
                        let meta = allEndings[endingID]
                        HStack(spacing: 8) {
                            Image(systemName: isUnlocked ? "checkmark.circle.fill" : "lock.fill")
                                .font(.caption)
                                .foregroundStyle(isUnlocked ? accent : palette.inkTelemetry.opacity(0.6))
                            Text(isUnlocked ? (meta?.badge.text(for: language) ?? endingID) : (tr ? "Kilitli Son" : "Locked Ending"))
                                .font(.caption.weight(endingID == currentEndingID ? .semibold : .regular))
                                .foregroundStyle(isUnlocked ? palette.inkPrimary : palette.inkTelemetry.opacity(0.75))
                            Spacer(minLength: 0)
                        }
                    }
                }
                .padding(10)
                .background(palette.wellBg.opacity(0.75), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            if !isPaid {
                Button(action: onOpenPaywall) {
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tr ? "SIRADAKİ HAT · KUZEY SIRTI" : "NEXT LINE · NORTH RIDGE")
                                .font(AppTypography.telemetry(size: 10.5).weight(.semibold))
                                .foregroundStyle(Color(red: 0.608, green: 0.796, blue: 0.906))
                            Text(tr ? "Kuzey Sırtı’nı ve Beklemesiz Tekrarı Aç" : "Unlock North Ridge & Instant Replays")
                                .font(AppTypography.action(size: 13))
                                .foregroundStyle(.white)
                        }
                        Spacer(minLength: 6)
                        Text(priceDisplay)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color(red: 0.94, green: 0.84, blue: 0.76), in: Capsule())
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color(red: 0.086, green: 0.169, blue: 0.239))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [.white.opacity(0.32), Color(red: 0.608, green: 0.796, blue: 0.906).opacity(0.45)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                ),
                                lineWidth: 1
                            )
                    )
                    .shadow(color: .black.opacity(0.18), radius: 6, y: 3)
                }
                .buttonStyle(LiquidSpringButtonStyle())
            }

            Button(action: onRestart) {
                Text(isWatchingAd ? (tr ? "Reklam açılıyor…" : "Opening ad…")
                    : isPaid ? (tr ? "Yeniden başla" : "Play again")
                    : (tr ? "Reklam izle ve yeniden başla" : "Watch ad and play again"))
                    .font(AppTypography.action(size: 14))
                    .foregroundStyle(palette.keyChosenText)
                    .frame(maxWidth: .infinity, minHeight: 46)
                    .modifier(LiquidPrimaryButtonSurface(palette: palette, tintOverride: isNegative ? accent : nil))
            }
            .buttonStyle(LiquidSpringButtonStyle())
            .disabled(isWatchingAd)

            Button(action: onHome) {
                Text(tr ? "Ana menüye dön" : "Main menu")
                    .font(AppTypography.action(size: 13.5))
                    .foregroundStyle(palette.inkPrimary)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .modifier(LiquidSecondaryButtonSurface(palette: palette))
            }
            .buttonStyle(LiquidSpringButtonStyle())
        }
        .padding(15)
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
                    shape.strokeBorder(accent, lineWidth: 1.5)
                )
                .shadow(color: .black.opacity(0.08), radius: 6, y: 3)
        )
        .padding(.top, 8)
    }
}

import SwiftUI

struct ActBreakGateCardView: View {
    let completedAct: Int
    let nextAct: Int
    let title: String
    let subtitle: String
    let isCleared: Bool
    let isWatchingAd: Bool
    let priceDisplay: String
    let language: AppLanguage
    let fontStyle: AppFontStyle
    let palette: StoryPalette
    let onWatchAd: () -> Void
    let onOpenPaywall: () -> Void

    var body: some View {
        let tr = language == .tr
        if isCleared {
            HStack(spacing: 8) {
                Rectangle().fill(palette.ruleHairline).frame(height: 1)
                Label(
                    tr ? "PERDE \(nextAct) · \(title)" : "ACT \(nextAct) · \(title)",
                    systemImage: "checkmark.circle.fill"
                )
                .font(AppTypography.telemetry(size: 11.5).weight(.semibold))
                .foregroundStyle(palette.accent)
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.center)
                Rectangle().fill(palette.ruleHairline).frame(height: 1)
            }
            .padding(.vertical, 8)
        } else {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(tr ? "PERDE ARASI · \(completedAct) ➔ \(nextAct)" : "ACT BREAK · \(completedAct) ➔ \(nextAct)")
                        .font(AppTypography.telemetry(size: 12).weight(.semibold))
                        .foregroundStyle(palette.accent)
                    Spacer()
                }

                Text(title)
                    .font(AppTypography.action(size: 16, weight: .bold))
                    .foregroundStyle(palette.inkPrimary)

                Text(subtitle)
                    .font(AppTypography.narrative(style: fontStyle, size: 13.5))
                    .foregroundStyle(palette.inkHistory)
                    .lineSpacing(4)

                Button(action: onWatchAd) {
                    HStack(spacing: 8) {
                        if isWatchingAd {
                            ProgressView()
                                .tint(palette.keyChosenText)
                            Text(tr ? "Reklam oynatılıyor..." : "Playing ad...")
                        } else {
                            Image(systemName: "play.rectangle.fill")
                            Text(tr ? "1 Reklam İzle ve \(nextAct). Perde'ye Geç" : "Watch 1 Ad to Unlock Act \(nextAct)")
                        }
                    }
                    .font(AppTypography.action(size: 13.5))
                    .foregroundStyle(palette.keyChosenText)
                    .frame(maxWidth: .infinity, minHeight: 46)
                    .modifier(LiquidPrimaryButtonSurface(palette: palette))
                }
                .buttonStyle(LiquidSpringButtonStyle())
                .disabled(isWatchingAd)

                Button(action: onOpenPaywall) {
                    Text(tr ? "Reklamsız + Tüm Hikâyeler (\(priceDisplay))" : "Ad-Free + All Stories (\(priceDisplay))")
                        .font(AppTypography.action(size: 13))
                        .foregroundStyle(palette.inkPrimary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .modifier(LiquidSecondaryButtonSurface(palette: palette))
                }
                .buttonStyle(LiquidSpringButtonStyle())
                .disabled(isWatchingAd)
            }
            .padding(15)
            .modifier(LiquidCardSurface(palette: palette, cornerRadius: 20))
            .padding(.vertical, 4)
        }
    }
}

struct AllAccessPaywallSheetView: View {
    @Bindable var profile: PlayerProfile
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private let surface = Color(red: 0.08, green: 0.13, blue: 0.18)
    private let cardBg = Color(red: 0.13, green: 0.19, blue: 0.25)
    private let warmGold = Color(red: 0.94, green: 0.84, blue: 0.76)

    var body: some View {
        let tr = profile.language == .tr
        let appTitle = profile.catalog.appTitle.text(for: profile.language)
        let priceLabel = profile.monetization.displayPrice
        let paidStories = profile.catalog.stories.filter { !$0.isFree }

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(tr ? "TEK SEFERLİK AÇILIM" : "ONE-TIME UNLOCK")
                                .font(AppTypography.telemetry(size: 11.5).weight(.semibold))
                                .foregroundStyle(warmGold)
                            Spacer()
                            Text(priceLabel)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.black)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(warmGold, in: Capsule())
                        }

                        Text(tr ? "\(appTitle) · Tam Erişim" : "\(appTitle) · All-Access")
                            .font(.system(.title2, design: .serif).weight(.semibold))
                            .foregroundStyle(.white)

                        Text(
                            tr
                                ? "Tek seferlik \(priceLabel) ile reklamlara veda et; kilitli tüm hikâyeleri ve eklenecek tüm yeni hatları kalıcı olarak aç."
                                : "Unlock every locked story, every upcoming Open Line release, and ad-free play forever with a single one-time \(priceLabel) purchase."
                        )
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.78))
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(tr ? "HİKÂYELER · \(paidStories.count) YENİ HAT" : "STORIES · \(paidStories.count) LINES")
                                .font(AppTypography.telemetry(size: 10.5).weight(.semibold))
                                .foregroundStyle(.white.opacity(0.65))
                            Spacer()
                            Text(tr ? "Kaydır →" : "Swipe →")
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(warmGold.opacity(0.85))
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(paidStories) { story in
                                    let pal = StoryPalette.palette(for: story.theme)
                                    VStack(alignment: .leading, spacing: 8) {
                                        HStack(spacing: 8) {
                                            Text(story.badge.text(for: profile.language))
                                                .font(AppTypography.telemetry(size: 10.5).weight(.semibold))
                                                .foregroundStyle(pal.windowSignal)
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 3)
                                                .background(Color.white.opacity(0.10), in: Capsule())

                                            Spacer()

                                            Image(systemName: story.isComingSoon ? "sparkles" : "lock.open.fill")
                                                .font(.caption)
                                                .foregroundStyle(pal.windowSignal)
                                        }

                                        Text(story.title.text(for: profile.language))
                                            .font(.system(.headline, design: .serif))
                                            .foregroundStyle(.white)
                                            .lineLimit(1)

                                        Text(story.synopsis.text(for: profile.language))
                                            .font(.caption)
                                            .foregroundStyle(.white.opacity(0.84))
                                            .lineSpacing(2.5)
                                            .lineLimit(3)
                                        Spacer(minLength: 0)
                                    }
                                    .frame(width: 242, alignment: .topLeading)
                                    .frame(minHeight: 132)
                                    .padding(14)
                                    .background(
                                        (reduceTransparency ? pal.windowTop : pal.windowTop.opacity(0.82)),
                                        in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                                            .strokeBorder(pal.windowSignal.opacity(0.38), lineWidth: 1)
                                    )
                                }
                            }
                            .padding(.horizontal, 20)
                        }
                        .padding(.horizontal, -20)
                    }

                    VStack(spacing: 12) {
                        benefitRow(
                            icon: "forward.end.fill",
                            title: tr ? "Beklemeleri İstediğin An Geç" : "Skip Story Waits Anytime",
                            desc: tr ? "Saatler süren beklemeleri tek dokunuşla bir sonraki mesaja sar." : "Jump past multi-hour waits straight to the next message."
                        )
                        benefitRow(
                            icon: "sparkles",
                            title: tr ? "Masa 7 — Reklamsız Tam Akış" : "Table 7 — Zero Act-Break Ads",
                            desc: tr ? "Perde araları ve finalden sonraki tüm tekrarlar reklamsız." : "All act breaks and every replay are ad-free."
                        )
                        benefitRow(
                            icon: "infinity",
                            title: tr ? "Gelecekteki Tüm Yeni Hikâyeler Dahil" : "All Future Story Releases Included",
                            desc: tr ? "Abonelik yok; tek ödeme ile tüm güncellemeler senin." : "No recurring subscription; one-time unlock."
                        )
                    }
                    .padding(14)
                    .background(
                        cardBg.opacity(reduceTransparency ? 1 : 0.72),
                        in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(.white.opacity(0.16), lineWidth: 1)
                    )
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 20)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 10) {
                    if let msg = profile.monetization.statusMessage {
                        Text(msg)
                            .font(.caption)
                            .foregroundStyle(warmGold)
                            .multilineTextAlignment(.center)
                    }

                    Button {
                        Task {
                            if await profile.monetization.purchaseAllAccess(language: profile.language) == true {
                                profile.applyAllAccessUnlock()
                                dismiss()
                            }
                        }
                    } label: {
                        HStack(spacing: 8) {
                            if profile.monetization.isPurchaseInProgress == true {
                                ProgressView().tint(.black)
                            }
                            Text(tr ? "Tam Erişimi Aç · \(priceLabel)" : "Unlock All-Access · \(priceLabel)")
                                .font(AppTypography.action(size: 15, weight: .bold))
                        }
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(warmGold, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .strokeBorder(.white.opacity(0.45), lineWidth: 1)
                        )
                        .shadow(color: .black.opacity(0.24), radius: 8, y: 4)
                    }
                    .buttonStyle(LiquidSpringButtonStyle())

                    Button {
                        Task {
                            if await profile.monetization.restorePurchases(language: profile.language) == true {
                                profile.applyAllAccessUnlock()
                                dismiss()
                            }
                        }
                    } label: {
                        Text(tr ? "Satın Alımı Geri Yükle" : "Restore Purchases")
                            .font(AppTypography.action(size: 13.5, weight: .medium))
                            .foregroundStyle(.white.opacity(0.90))
                            .frame(maxWidth: .infinity, minHeight: 42)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(.white.opacity(0.08))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(.white.opacity(0.22), lineWidth: 1)
                            )
                    }
                    .buttonStyle(LiquidSpringButtonStyle())
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 14)
                .background {
                    if reduceTransparency {
                        surface
                    } else {
                        Rectangle()
                            .fill(.ultraThinMaterial)
                            .overlay(surface.opacity(0.68))
                    }
                }
                .overlay(alignment: .top) {
                    Rectangle().fill(.white.opacity(0.14)).frame(height: 0.5)
                }
            }
            .background(surface.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(tr ? "Tam Erişim" : "All-Access")
                        .font(.system(.headline, design: .serif))
                        .foregroundStyle(.white)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button(tr ? "Kapat" : "Close") { dismiss() }
                        .foregroundStyle(warmGold)
                }
            }
        }
        .preferredColorScheme(.dark)
        .tint(warmGold)
        .presentationDragIndicator(.visible)
    }

    private func benefitRow(icon: String, title: String, desc: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.body.weight(.semibold))
                .foregroundStyle(warmGold)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                Text(desc).font(.caption).foregroundStyle(.white.opacity(0.72))
            }
            Spacer(minLength: 0)
        }
    }
}

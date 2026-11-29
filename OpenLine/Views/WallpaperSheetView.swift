import SwiftUI
import ImageIO
import UIKit

struct WallpaperSheetView: View {
    @Bindable var profile: PlayerProfile
    var onOpenPaywall: () -> Void = {}
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private let warmGold = Color(red: 0.94, green: 0.78, blue: 0.68)
    private let surface = Color(red: 0.08, green: 0.13, blue: 0.18)

    var body: some View {
        let tr = profile.language == .tr
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    LazyVGrid(columns: [
                        GridItem(.flexible(), spacing: 14),
                        GridItem(.flexible(), spacing: 14)
                    ], spacing: 14) {
                        ForEach(HomeWallpaper.allCases) { item in
                            wallpaperCard(for: item, tr: tr)
                        }
                    }

                    if profile.isWatchingWallpaperAd {
                        Label(
                            tr ? "Ödüllü reklam açılıyor…" : "Opening rewarded ad…",
                            systemImage: "play.rectangle.fill"
                        )
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(warmGold)
                    } else if profile.wallpaperAdFailed {
                        Text(tr ? "Reklam yüklenemedi. Tekrar deneyebilirsin." : "Ad unavailable. Please try again.")
                            .font(.footnote)
                            .foregroundStyle(.white.opacity(0.84))
                    }

                    upcomingCard(tr: tr)
                }
                .padding(16)
            }
            .scrollIndicators(.hidden)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(tr ? "Duvar Kâğıtları" : "Wallpapers")
                        .font(.system(.title2, design: .serif))
                        .accessibilityAddTraits(.isHeader)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(tr ? "Kapat" : "Done") { dismiss() }
                }
            }
        }
        .tint(warmGold)
        .preferredColorScheme(.dark)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(
            reduceTransparency
                ? AnyShapeStyle(Color(red: 0.07, green: 0.11, blue: 0.15))
                : AnyShapeStyle(.ultraThinMaterial)
        )
    }

    @ViewBuilder
    private func wallpaperCard(for item: HomeWallpaper, tr: Bool) -> some View {
        let selected = profile.wallpaper == item
        let unlocked = profile.isWallpaperUnlocked(item)
        let needsAd = item.isFree && item.requiresRewardedAd && !unlocked
        let paidLocked = !item.isFree && !unlocked

        Button {
            profile.haptics?.selectionTick()
            if unlocked {
                profile.selectWallpaper(item)
            } else if needsAd {
                Task { await profile.unlockWallpaperWithAd(item) }
            } else {
                onOpenPaywall()
            }
        } label: {
            GeometryReader { geo in
                ZStack {
                    cardBackdrop(for: item)
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()

                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0.45),
                            .init(color: .black.opacity(0.78), location: 1)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(paidLocked ? (tr ? "Tam Erişim" : "All-Access") : needsAd ? (tr ? "Reklamla Aç" : "Watch Ad") : (tr ? "Ücretsiz" : "Free"))
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(needsAd ? warmGold : .white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3.5)
                                .modifier(WallpaperGlassBadge(radius: 999))

                            Spacer()

                            Image(systemName: selected ? "checkmark.circle.fill" : (needsAd ? "play.circle.fill" : (paidLocked ? "lock.circle.fill" : "circle")))
                                .font(.title3.weight(.semibold))
                                .foregroundStyle((selected || needsAd) ? warmGold : .white.opacity(0.78))
                                .shadow(color: .black.opacity(0.45), radius: 3, y: 1)
                        }

                        Spacer()

                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title(for: profile.language))
                                .font(.headline.weight(.bold))
                                .foregroundStyle(.white)
                            Text(item.subtitle(for: profile.language))
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.84))
                        }
                        .shadow(color: .black.opacity(0.55), radius: 3, y: 1)
                    }
                    .padding(12)
                }
            }
            .aspectRatio(9.0 / 16.5, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(
                        selected ? warmGold : .white.opacity(0.26),
                        lineWidth: selected ? 2 : 1
                    )
            )
            .shadow(color: .black.opacity(selected ? 0.42 : 0.28), radius: selected ? 14 : 10, y: 5)
        }
        .buttonStyle(.plain)
        .disabled(profile.isWatchingWallpaperAd)
        .accessibilityLabel("\(item.title(for: profile.language)), \(item.subtitle(for: profile.language))")
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }

    @ViewBuilder
    private func cardBackdrop(for item: HomeWallpaper) -> some View {
        switch item {
        case .adalar:
            if let hourly = currentHourlyWallpaper() {
                Image(uiImage: hourly).resizable().scaledToFill()
            } else {
                Image("NightCity").resizable().scaledToFill()
            }
        case .openLine:
            Image("DoorWallpaper").resizable().scaledToFill()
        }
    }

    @ViewBuilder
    private func upcomingCard(tr: Bool) -> some View {
        if profile.isAllAccessUnlocked {
            Label(
                tr ? "Gelecekteki tüm duvar kâğıtları Tam Erişim ile açık" : "All future wallpapers unlocked with All-Access",
                systemImage: "checkmark.seal.fill"
            )
            .font(.subheadline.weight(.medium))
            .foregroundStyle(warmGold)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .modifier(WallpaperGlassCard(radius: 18, shade: surface))
        } else {
            Button(action: onOpenPaywall) {
                HStack(spacing: 12) {
                    Image(systemName: "sparkles")
                        .font(.title3)
                        .foregroundStyle(warmGold)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(tr ? "Yeni Duvar Kâğıtları Tam Erişim’de" : "Upcoming Wallpapers in All-Access")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                        Text(
                            tr
                                ? "Gelecekte eklenecek özel duvar kâğıtları ücretli sürümde açılır · \(profile.monetization.displayPrice)"
                                : "Future exclusive wallpapers unlock with the full version · \(profile.monetization.displayPrice)"
                        )
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.78))
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.7))
                }
                .padding(14)
                .modifier(WallpaperGlassCard(radius: 18, shade: surface))
            }
            .buttonStyle(.plain)
        }
    }

    private func currentHourlyWallpaper() -> UIImage? {
        let hour = Calendar.autoupdatingCurrent.component(.hour, from: Date())
        let name = String(format: "%02d", hour)
        return Bundle.main.url(forResource: name, withExtension: "webp", subdirectory: "wallpapers")
            .flatMap { CGImageSourceCreateWithURL($0 as CFURL, nil) }
            .flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) }
            .map { UIImage(cgImage: $0) }
    }
}

private struct WallpaperGlassBadge: ViewModifier {
    let radius: CGFloat
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    @ViewBuilder
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        if reduceTransparency {
            content.background(Color.black.opacity(0.75), in: shape)
        } else if #available(iOS 26.0, *) {
            content.glassEffect(.clear.tint(.black.opacity(0.28)), in: shape)
        } else {
            content.background(.ultraThinMaterial, in: shape)
                .overlay(shape.strokeBorder(.white.opacity(0.28), lineWidth: 0.7))
        }
    }
}

private struct WallpaperGlassCard: ViewModifier {
    let radius: CGFloat
    let shade: Color
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    @ViewBuilder
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        if reduceTransparency {
            content.background(shade, in: shape)
        } else if #available(iOS 26.0, *) {
            content.glassEffect(.clear.tint(shade.opacity(0.28)).interactive(), in: shape)
        } else {
            content
                .background(shade.opacity(0.32), in: shape)
                .background(.ultraThinMaterial, in: shape)
                .overlay(shape.strokeBorder(.white.opacity(0.24), lineWidth: 0.8))
        }
    }
}

import SwiftUI

struct ChronoChassisView: View {
    @Bindable var engine: StoryEngine
    var canRead = true
    var isNight = false
    let onHome: () -> Void
    let onSettings: () -> Void

    var body: some View {
        let palette = StoryPalette.palette(for: engine.activeStory.theme, isNight: isNight)

        ZStack {
            palette.wellBg.ignoresSafeArea()

            if engine.activeStory.theme == .warmRose {
                GeometryReader { geo in
                    Image(isNight ? "ChatBgWarmRoseNight" : "ChatBgWarmRose")
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                }
                .ignoresSafeArea()
                .allowsHitTesting(false)
                .accessibilityHidden(true)

                LinearGradient(
                    stops: isNight ? [
                        .init(color: palette.wellBg.opacity(0.28), location: 0),
                        .init(color: palette.wellBg.opacity(0.14), location: 0.22),
                        .init(color: palette.wellBg.opacity(0.22), location: 1)
                    ] : [
                        .init(color: palette.wellBg.opacity(0.52), location: 0),
                        .init(color: palette.wellBg.opacity(0.18), location: 0.18),
                        .init(color: palette.wellBg.opacity(0.16), location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }

            ReceiverTimelineView(
                engine: engine,
                canRead: canRead,
                onHome: onHome,
                onSettings: onSettings,
                paletteOverride: palette
            )
            .id(engine.sessionID)
        }
        .animation(.easeInOut(duration: 0.28), value: engine.activeStory.id)
        .animation(.easeInOut(duration: 0.35), value: isNight)
    }
}

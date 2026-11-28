import SwiftUI
import ImageIO
import UIKit

struct NightInboxView: View {
    @Bindable var directory: LineDirectory
    let onSettings: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    var body: some View {
        let profile = directory.profile
        let tr = profile.language == .tr
        ZStack {
            HourlyCityView().ignoresSafeArea()
            LinearGradient(stops: [
                .init(color: Color(red: 0.08, green: 0.14, blue: 0.20).opacity(0.40), location: 0),
                .init(color: .black.opacity(0.32), location: 0.27),
                .init(color: .clear, location: 0.55),
                .init(color: .black.opacity(0.16), location: 1)
            ], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            content(profile, tr: tr)
        }
        .foregroundStyle(.white)
        .environment(\.locale, Locale(identifier: tr ? "tr_TR" : "en_US"))
    }

    private func content(_ profile: PlayerProfile, tr: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(profile.catalog.appTitle.text(for: profile.language))
                    .font(.system(.title2, design: .serif)).accessibilityAddTraits(.isHeader)
                Spacer()
                Button(action: onSettings) {
                    Image(systemName: "gearshape").frame(width: 44, height: 44)
                }.buttonStyle(.plain).modifier(InboxGlass(radius: 22))
                    .accessibilityLabel(tr ? "Ayarlar" : "Settings")
            }
            .padding(.horizontal, 6)
            TimelineView(.everyMinute) { time in
                VStack(spacing: 3) {
                    Text(time.date, format: .dateTime.weekday(.wide).day().month(.wide))
                        .font(.subheadline.weight(.semibold)).tracking(0.7)
                    Text(time.date, style: .time)
                        .font(.system(size: verticalSizeClass == .compact ? 40 : 88, weight: .thin)).monospacedDigit()
                        .minimumScaleFactor(0.62).lineLimit(1)
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .shadow(color: .black.opacity(0.6), radius: 7, y: 2)
            }.padding(.top, verticalSizeClass == .compact ? 0 : 19).padding(.horizontal, 6)
            GeometryReader { area in
                ScrollView(.vertical) {
                    messages
                        .padding(.horizontal, 16)
                        .padding(.bottom, 12)
                        .frame(minHeight: area.size.height, alignment: .bottom)
                        .padding(.bottom, min(area.size.height * 0.48, 230))
                }
                .scrollIndicators(.hidden)
            }
            .padding(.horizontal, -16)
        }.padding(.horizontal, 16)
    }

    private var messages: some View {
        VStack(spacing: 8) {
            ForEach(directory.lines, id: \.activeStory.id) { line in
                let story = line.activeStory
                let expanded = directory.expandedID == story.id
                InboxMessageView(line: line, expanded: expanded,
                    onExpand: {
                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                            directory.expandedID = expanded ? nil : story.id
                        }
                    }, onOpen: { directory.open(line) })
            }
        }
    }
}

private struct InboxGlass: ViewModifier {
    let radius: CGFloat
    var shade = Color(red: 0.08, green: 0.13, blue: 0.18)
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    @ViewBuilder
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        if reduceTransparency {
            content.background(shade, in: shape)
        } else if #available(iOS 26.0, *) {
            content.glassEffect(.regular.tint(shade.opacity(0.58)), in: shape)
                .environment(\.colorScheme, .dark)
        } else {
            content.background(shade.opacity(0.5), in: shape)
                .background(.regularMaterial, in: shape)
                .overlay(shape.strokeBorder(.white.opacity(0.22)).allowsHitTesting(false))
                .environment(\.colorScheme, .dark)
        }
    }
}

private struct HourlyCityView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var frame: (hour: Int, image: UIImage)?

    var body: some View {
        TimelineView(.everyMinute) { context in
            let hour = Calendar.autoupdatingCurrent.component(.hour, from: context.date)
            Color(red: 0.05, green: 0.08, blue: 0.11)
                .overlay {
                    ZStack {
                        Image("NightCity").resizable().scaledToFill()
                        if let frame {
                            Image(uiImage: frame.image).resizable().scaledToFill()
                                .id(frame.hour)
                                .transition(.opacity)
                        }
                    }
                }
                .clipped()
                .onChange(of: hour, initial: true) { _, hour in
                    let name = String(format: "%02d", hour)
                    let next = Bundle.main.url(forResource: name, withExtension: "webp", subdirectory: "wallpapers")
                        .flatMap { CGImageSourceCreateWithURL($0 as CFURL, nil) }
                        .flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) }
                        .map { UIImage(cgImage: $0) }
                    if let next {
                        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.45)) { frame = (hour, next) }
                    }
                }
        }.accessibilityHidden(true)
    }
}

private struct InboxMessageView: View {
    let line: StoryEngine
    let expanded: Bool
    let onExpand: () -> Void
    let onOpen: () -> Void

    var body: some View {
        let s = line.activeStory
        let lang = line.language
        let tr = lang == .tr
        let locked = !s.isFree && !line.isAllAccessUnlocked
        let sender = s.senderName.text(for: lang)
        let direct = line.hasStarted && !locked
        let latest = line.latestMessage
        let unread = line.unreadMessageCount
        let inboxState = line.inboxState
        let endingsCount = line.unlockedEndings.count
        let totalEndings = max(1, s.endings.count)
        VStack(alignment: .leading, spacing: 0) {
            Button(action: direct ? onOpen : onExpand) {
                HStack(alignment: .top, spacing: 12) {
                    Text(String(sender.prefix(1)))
                        .font(.system(.title2, design: .serif).italic())
                        .frame(width: 42, height: 42)
                        .background(
                            LinearGradient(colors: [line.palette.keyChosenTop, line.palette.keyChosenBottom],
                                           startPoint: .topLeading, endPoint: .bottomTrailing),
                            in: RoundedRectangle(cornerRadius: 10)
                        )
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(sender).font(.headline)
                            if unread > 0 && !locked {
                                Text("\(unread)")
                                    .font(.caption2.monospacedDigit().weight(.bold))
                                    .foregroundStyle(.black)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 1.5)
                                    .background(line.palette.windowSignal, in: Capsule())
                                    .accessibilityLabel(tr ? "\(unread) okunmamış mesaj" : "\(unread) unread messages")
                            }
                        }
                        HStack(spacing: 6) {
                            Text(s.title.text(for: lang)).font(.caption.weight(.medium))
                                .foregroundStyle(line.palette.windowSignal)
                            if endingsCount > 0 {
                                endingsBadge(count: endingsCount, total: totalEndings, tr: tr)
                            }
                        }
                        Text(latest?.text ?? s.invitation.text(for: lang)).font(.subheadline)
                            .lineLimit(expanded ? nil : 2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    VStack(alignment: .trailing, spacing: 6) {
                        if !locked {
                            statePill(for: inboxState, latestDate: latest?.date, tr: tr)
                        }
                        Image(systemName: locked ? "lock" : expanded ? "chevron.down" : "chevron.right")
                            .font(.caption.weight(.semibold))
                            .accessibilityHidden(!locked)
                            .accessibilityLabel(tr ? "Kilitli" : "Locked")
                    }
                    .foregroundStyle(.white.opacity(0.84))
                    .padding(.top, 3)
                }.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
            }.buttonStyle(.plain)
            if expanded && !direct {
                Divider().overlay(.white.opacity(0.2)).padding(.vertical, 10)
                Text(s.synopsis.text(for: lang)).font(.subheadline)
                if endingsCount > 0 {
                    endingsBadge(count: endingsCount, total: totalEndings, tr: tr)
                        .padding(.top, 8)
                }
                if locked {
                    Text(line.profile.monetization.displayPrice).font(.caption).padding(.top, 6)
                }
                Button(action: onOpen) {
                    Text(actionTitle(locked: locked, tr: tr))
                        .font(.headline).frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(.black).background(line.palette.keyWhiteBottom, in: RoundedRectangle(cornerRadius: 12))
                }.buttonStyle(.plain).padding(.top, 10)
            }
        }.padding(13)
        .modifier(InboxGlass(radius: 22, shade: line.palette.windowTop))
        .shadow(color: .black.opacity(0.22), radius: 9, y: 5)
    }

    @ViewBuilder
    private func statePill(for state: LineInboxState, latestDate: Date?, tr: Bool) -> some View {
        switch state {
        case .waiting(let start, let end) where start <= end:
            HStack(spacing: 4) {
                Image(systemName: "clock")
                Text(timerInterval: start...end, countsDown: true)
                    .monospacedDigit()
            }
            .font(.caption2.weight(.semibold))
            .foregroundStyle(line.palette.windowSignal)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(Color.white.opacity(0.11), in: Capsule())

        case .awaitingChoice:
            HStack(spacing: 4) {
                Circle()
                    .fill(line.palette.windowSignal)
                    .frame(width: 6, height: 6)
                Text(tr ? "Yanıt bekliyor" : "Your turn")
            }
            .font(.caption2.weight(.semibold))
            .foregroundStyle(line.palette.windowSignal)

        case .awaitingGate:
            Text(tr ? "Perde arası" : "Act break")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(line.palette.windowSignal)

        case .ended:
            Text(tr ? "Tamamlandı" : "Completed")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.75))

        default:
            if let latestDate {
                Text(latestDate, style: .time)
                    .font(.caption2)
                    .monospacedDigit()
            }
        }
    }

    private func endingsBadge(count: Int, total: Int, tr: Bool) -> some View {
        HStack(spacing: 4) {
            ForEach(0..<total, id: \.self) { index in
                Circle()
                    .fill(index < count ? line.palette.windowSignal : Color.white.opacity(0.28))
                    .frame(width: 5, height: 5)
            }
            Text(tr ? "\(count)/\(total) Son" : "\(count)/\(total) Endings")
                .font(.caption2.weight(.medium))
                .foregroundStyle(.white.opacity(0.78))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(tr ? "\(total) sondan \(count) tanesi keşfedildi" : "\(count) of \(total) endings discovered")
    }

    private func actionTitle(locked: Bool, tr: Bool) -> String {
        if locked { return tr ? "Tam Erişimi aç" : "Unlock All Access" }
        return tr ? "Hatta bağlan" : "Connect"
    }
}

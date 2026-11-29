import SwiftUI

struct SettingsSheetView: View {
    @Bindable var profile: PlayerProfile
    var activeLineTitle: String? = nil
    var activeLineTheme: StoryThemeID = .warmRose
    var onOpenPaywall: () -> Void = {}
    var onResetActiveLine: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @State private var confirmReset = false
    private let surface = Color(red: 0.09, green: 0.15, blue: 0.18)
    private let row = Color(red: 0.15, green: 0.22, blue: 0.26)
    private let warmGold = Color(red: 0.91, green: 0.76, blue: 0.65)

    var body: some View {
        let tr = profile.language == .tr
        NavigationStack {
            Form {
                Section {
                    Picker(tr ? "Dil" : "Language", selection: $profile.language) {
                        ForEach(AppLanguage.allCases) { lang in Text(lang.displayLabel).tag(lang) }
                    }
                    Picker(tr ? "Mesaj yazısı" : "Message font", selection: $profile.fontStyle) {
                        ForEach(AppFontStyle.allCases) { style in Text(style.title(for: profile.language)).tag(style) }
                    }
                    Text(tr ? "Merhaba, mesajım ulaştı mı?" : "Hello, did my message reach you?")
                        .font(AppTypography.narrative(style: profile.resolvedMessageFont(for: activeLineTheme), size: profile.chatTextSize.pointSize))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(9)
                        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
                    Picker(tr ? "Cevap yazısı" : "Reply font", selection: $profile.replyFontStyle) {
                        ForEach(ReplyFontStyle.allCases) { style in Text(style.title(for: profile.language)).tag(style) }
                    }
                    Text(tr ? "Biraz bekle, buradayım." : "Give it a moment. I'm here.")
                        .font(AppTypography.reply(style: profile.replyFontStyle, size: profile.chatTextSize.pointSize))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(9)
                        .background(Color.white.opacity(0.08),
                                    in: UnevenRoundedRectangle(topLeadingRadius: 10, bottomLeadingRadius: 10,
                                                              bottomTrailingRadius: 10, topTrailingRadius: 4))
                    Picker(tr ? "Yazı tipi boyutu" : "Font size", selection: $profile.chatTextSize) {
                        ForEach(ChatTextSize.allCases) { size in Text(size.title(for: profile.language)).tag(size) }
                    }
                    Toggle(tr ? "Ses efektleri" : "Sound effects", isOn: Binding(get: { !profile.isMuted }, set: { profile.isMuted = !$0 }))
                    Toggle(tr ? "Titreşim" : "Haptics", isOn: Binding(get: { !profile.isHapticsMuted }, set: { profile.isHapticsMuted = !$0 }))
                }.listRowBackground(row.opacity(reduceTransparency ? 1 : 0.64))
                Section {
                    if profile.isAllAccessUnlocked {
                        Label(tr ? "Tam Erişim Aktif" : "All-Access Unlocked", systemImage: "checkmark.seal.fill")
                            .foregroundStyle(warmGold)
                    } else {
                        Button {
                            onOpenPaywall()
                        } label: {
                            HStack {
                                Label(
                                    tr ? "Tam Erişimi Aç · \(profile.monetization.displayPrice)" : "Unlock All-Access · \(profile.monetization.displayPrice)",
                                    systemImage: "sparkles"
                                )
                                .foregroundStyle(warmGold)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Button {
                            Task {
                                if await profile.monetization.restorePurchases(language: profile.language) {
                                    profile.applyAllAccessUnlock()
                                }
                            }
                        } label: {
                            HStack {
                                Text(tr ? "Satın Alımı Geri Yükle" : "Restore Purchases")
                                Spacer()
                                if profile.monetization.isPurchaseInProgress {
                                    ProgressView()
                                }
                            }
                        }
                        .disabled(profile.monetization.isPurchaseInProgress)
                        if let msg = profile.monetization.statusMessage {
                            Text(msg)
                                .font(.caption)
                                .foregroundStyle(warmGold)
                        }
                    }
                }.listRowBackground(row.opacity(reduceTransparency ? 1 : 0.64))
                if let onResetActiveLine {
                    Section {
                        Button(role: .destructive) {
                            confirmReset = true
                        } label: {
                            Label(
                                tr ? "Aktif Hattı Sıfırla" : "Reset Current Line",
                                systemImage: "arrow.counterclockwise"
                            )
                        }
                    }.listRowBackground(row.opacity(reduceTransparency ? 1 : 0.64))
                }
                Section {
                    LabeledContent(tr ? "Sürüm" : "Version", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.1")
                }.listRowBackground(row.opacity(reduceTransparency ? 1 : 0.64))
            }
            .scrollContentBackground(.hidden)
            .background(reduceTransparency ? surface : .clear)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(tr ? "Ayarlar" : "Settings")
                        .font(.system(.title2, design: .serif))
                        .accessibilityAddTraits(.isHeader)
                }
                ToolbarItem(placement: .confirmationAction) { Button(tr ? "Kapat" : "Done") { dismiss() } }
            }
        }
        .tint(warmGold)
        .preferredColorScheme(.dark)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .confirmationDialog(
            tr ? "Hattı sıfırla?" : "Reset line?",
            isPresented: $confirmReset,
            titleVisibility: .visible
        ) {
            Button(tr ? "Baştan Başla" : "Reset Line", role: .destructive) {
                onResetActiveLine?()
                dismiss()
            }
            Button(tr ? "Vazgeç" : "Cancel", role: .cancel) {}
        } message: {
            Text(
                tr
                    ? "\(activeLineTitle ?? "Seçili hat") için mevcut sohbet temizlenecek. Açtığın finaller korunur."
                    : "The current conversation for \(activeLineTitle ?? "this line") will restart. Unlocked endings stay saved."
            )
        }
    }
}

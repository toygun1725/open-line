import Foundation

enum HomeWallpaper: String, Codable, CaseIterable, Identifiable {
    case openLine = "open_line"
    case adalar = "adalar"

    var id: String { rawValue }

    var isFree: Bool {
        switch self {
        case .openLine, .adalar: return true
        }
    }

    var requiresRewardedAd: Bool {
        self == .adalar
    }

    var isHourlyDynamic: Bool {
        self == .adalar
    }

    func title(for language: AppLanguage) -> String {
        switch self {
        case .adalar: return "Adalar"
        case .openLine: return "Open Line"
        }
    }

    func subtitle(for language: AppLanguage) -> String {
        switch self {
        case .adalar:
            return language == .tr ? "24 saat canlı döngü" : "24-hour live cycle"
        case .openLine:
            return language == .tr ? "Sabit görünüm" : "Static look"
        }
    }
}

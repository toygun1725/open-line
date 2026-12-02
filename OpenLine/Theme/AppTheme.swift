import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct StoryPalette {
    let chassisTop: Color
    let chassisMid: Color
    let chassisBottom: Color
    let windowTop: Color
    let windowBottom: Color
    let windowBorder: Color
    let windowSignal: Color
    let wellBg: Color

    let plateTop: Color
    let plateBottom: Color
    let plateBorder: Color

    let inkPrimary: Color
    let inkHistory: Color
    let inkTelemetry: Color
    let ruleHairline: Color
    let accent: Color

    let keyWhiteTop: Color
    let keyWhiteBottom: Color
    let keyWhiteBorder: Color

    let keyChosenTop: Color
    let keyChosenBottom: Color
    let keyChosenBorder: Color
    let keyChosenSkirt: Color
    let keyChosenText: Color
    let keyStoneText: Color

    let criticalCrimson: Color

    let allowsIntegrityErosion: Bool
    let bubbleOuterRadius: CGFloat
    let bubbleInnerRadius: CGFloat
    let usesEditorialSystemRow: Bool

    static let iceBlue = StoryPalette(
        chassisTop: Color(red: 0.929, green: 0.961, blue: 0.988),      // #EDF5FC
        chassisMid: Color(red: 0.878, green: 0.925, blue: 0.969),      // #E0ECF7
        chassisBottom: Color(red: 0.824, green: 0.886, blue: 0.945),   // #D2E2F1
        windowTop: Color(red: 0.129, green: 0.216, blue: 0.294),       // #21374B
        windowBottom: Color(red: 0.086, green: 0.169, blue: 0.239),    // #162B3D
        windowBorder: Color.white.opacity(0.23),
        windowSignal: Color(red: 0.608, green: 0.796, blue: 0.906),    // #9BCBE7
        wellBg: Color(red: 0.875, green: 0.918, blue: 0.941),          // #DFEAF0
        plateTop: Color(red: 0.984, green: 0.996, blue: 1.000),
        plateBottom: Color(red: 0.945, green: 0.976, blue: 0.996),     // #F1F9FE
        plateBorder: Color(red: 0.749, green: 0.835, blue: 0.906),     // #BFD5E7
        inkPrimary: Color(red: 0.059, green: 0.110, blue: 0.165),      // #0F1C2A
        inkHistory: Color(red: 0.145, green: 0.220, blue: 0.294),      // #25384B
        inkTelemetry: Color(red: 0.243, green: 0.329, blue: 0.412),    // #3E5469
        ruleHairline: Color(red: 0.710, green: 0.804, blue: 0.886),    // #B5CDE2
        accent: Color(red: 0.082, green: 0.369, blue: 0.584),          // #155E95
        keyWhiteTop: Color.white,
        keyWhiteBottom: Color(red: 0.914, green: 0.953, blue: 0.988),  // #E9F3FC
        keyWhiteBorder: Color(red: 0.639, green: 0.753, blue: 0.851),  // #A3C0D9
        keyChosenTop: Color(red: 0.118, green: 0.451, blue: 0.690),    // #1E73B0
        keyChosenBottom: Color(red: 0.059, green: 0.282, blue: 0.459), // #0F4875
        keyChosenBorder: Color(red: 0.043, green: 0.204, blue: 0.341),
        keyChosenSkirt: Color(red: 0.031, green: 0.149, blue: 0.251),
        keyChosenText: Color(red: 0.969, green: 0.988, blue: 1.000),
        keyStoneText: Color(red: 0.235, green: 0.329, blue: 0.420),
        criticalCrimson: Color(red: 0.722, green: 0.180, blue: 0.165),
        allowsIntegrityErosion: true,
        bubbleOuterRadius: 12,
        bubbleInnerRadius: 4,
        usesEditorialSystemRow: false
    )

    static let warmRose = StoryPalette(
        chassisTop: Color(red: 0.992, green: 0.953, blue: 0.957),      // #FDF3F4
        chassisMid: Color(red: 0.969, green: 0.906, blue: 0.918),      // #F7E7EA
        chassisBottom: Color(red: 0.941, green: 0.859, blue: 0.875),   // #F0DBDF
        windowTop: Color(red: 0.270, green: 0.153, blue: 0.223),       // #452739
        windowBottom: Color(red: 0.220, green: 0.125, blue: 0.184),    // #38202F
        windowBorder: Color.white.opacity(0.23),
        windowSignal: Color(red: 0.898, green: 0.643, blue: 0.671),    // #E5A4AB
        wellBg: Color(red: 0.945, green: 0.886, blue: 0.878),          // #F1E2E0
        plateTop: Color(red: 1.000, green: 0.988, blue: 0.992),
        plateBottom: Color(red: 0.996, green: 0.957, blue: 0.965),     // #FEF4F6
        plateBorder: Color(red: 0.902, green: 0.796, blue: 0.820),     // #E6CBD1
        inkPrimary: Color(red: 0.137, green: 0.067, blue: 0.086),      // #231116
        inkHistory: Color(red: 0.251, green: 0.153, blue: 0.180),      // #40272E
        inkTelemetry: Color(red: 0.388, green: 0.267, blue: 0.298),    // #63444C
        ruleHairline: Color(red: 0.875, green: 0.757, blue: 0.784),    // #DFC1C8
        accent: Color(red: 0.722, green: 0.200, blue: 0.322),          // #B83352
        keyWhiteTop: Color.white,
        keyWhiteBottom: Color(red: 0.984, green: 0.937, blue: 0.945),  // #FBEFF1
        keyWhiteBorder: Color(red: 0.851, green: 0.714, blue: 0.745),  // #D9B6BE
        keyChosenTop: Color(red: 0.800, green: 0.255, blue: 0.384),    // #CC4162
        keyChosenBottom: Color(red: 0.588, green: 0.145, blue: 0.255), // #962541
        keyChosenBorder: Color(red: 0.459, green: 0.106, blue: 0.192),
        keyChosenSkirt: Color(red: 0.349, green: 0.075, blue: 0.141),
        keyChosenText: Color(red: 1.000, green: 0.980, blue: 0.984),
        keyStoneText: Color(red: 0.388, green: 0.267, blue: 0.298),
        criticalCrimson: Color(red: 0.722, green: 0.180, blue: 0.165),
        allowsIntegrityErosion: false,
        bubbleOuterRadius: 18,
        bubbleInnerRadius: 6,
        usesEditorialSystemRow: true
    )

    static let warmRoseNight = StoryPalette(
        chassisTop: Color(red: 0.106, green: 0.063, blue: 0.086),      // #1B1016
        chassisMid: Color(red: 0.086, green: 0.051, blue: 0.071),      // #160D12
        chassisBottom: Color(red: 0.071, green: 0.039, blue: 0.055),   // #120A0E
        windowTop: Color(red: 0.180, green: 0.102, blue: 0.145),       // #2E1A25
        windowBottom: Color(red: 0.141, green: 0.078, blue: 0.114),    // #24141D
        windowBorder: Color.white.opacity(0.22),
        windowSignal: Color(red: 0.941, green: 0.706, blue: 0.733),    // #F0B4BB
        wellBg: Color(red: 0.086, green: 0.051, blue: 0.071),          // #160D12
        plateTop: Color(red: 0.247, green: 0.165, blue: 0.208),        // #3F2A35
        plateBottom: Color(red: 0.216, green: 0.137, blue: 0.180),     // #37232E
        plateBorder: Color(red: 0.957, green: 0.761, blue: 0.784).opacity(0.28),
        inkPrimary: Color(red: 0.980, green: 0.941, blue: 0.933),      // #FAF0EE
        inkHistory: Color(red: 0.886, green: 0.816, blue: 0.831),      // #E2D0D4
        inkTelemetry: Color(red: 0.769, green: 0.647, blue: 0.682),    // #C4A5AE
        ruleHairline: Color(red: 0.941, green: 0.706, blue: 0.733).opacity(0.20),
        accent: Color(red: 0.820, green: 0.302, blue: 0.447),          // #D14D72
        keyWhiteTop: Color(red: 0.278, green: 0.188, blue: 0.235),     // #47303C
        keyWhiteBottom: Color(red: 0.239, green: 0.157, blue: 0.200),  // #3D2833
        keyWhiteBorder: Color(red: 0.820, green: 0.302, blue: 0.447),  // #D14D72
        keyChosenTop: Color(red: 0.702, green: 0.212, blue: 0.349),    // #B33659
        keyChosenBottom: Color(red: 0.545, green: 0.145, blue: 0.259), // #8B2542
        keyChosenBorder: Color(red: 0.769, green: 0.282, blue: 0.412), // #C44869
        keyChosenSkirt: Color(red: 0.302, green: 0.071, blue: 0.137),  // #4D1223
        keyChosenText: Color(red: 1.000, green: 0.969, blue: 0.973),   // #FFF7F8
        keyStoneText: Color(red: 0.769, green: 0.647, blue: 0.682),
        criticalCrimson: Color(red: 0.851, green: 0.325, blue: 0.310),
        allowsIntegrityErosion: false,
        bubbleOuterRadius: 18,
        bubbleInnerRadius: 6,
        usesEditorialSystemRow: true
    )

    static let iceBlueNight = StoryPalette(
        chassisTop: Color(red: 0.059, green: 0.102, blue: 0.141),      // #0F1A24
        chassisMid: Color(red: 0.043, green: 0.078, blue: 0.110),      // #0B141C
        chassisBottom: Color(red: 0.031, green: 0.063, blue: 0.090),   // #081017
        windowTop: Color(red: 0.106, green: 0.192, blue: 0.267),       // #1B3144
        windowBottom: Color(red: 0.075, green: 0.145, blue: 0.208),    // #132535
        windowBorder: Color.white.opacity(0.22),
        windowSignal: Color(red: 0.608, green: 0.796, blue: 0.906),    // #9BCBE7
        wellBg: Color(red: 0.043, green: 0.078, blue: 0.110),          // #0B141C
        plateTop: Color(red: 0.141, green: 0.227, blue: 0.306),        // #243A4E
        plateBottom: Color(red: 0.118, green: 0.196, blue: 0.267),     // #1E3244
        plateBorder: Color(red: 0.608, green: 0.796, blue: 0.906).opacity(0.28),
        inkPrimary: Color(red: 0.941, green: 0.969, blue: 0.988),      // #F0F7FC
        inkHistory: Color(red: 0.812, green: 0.878, blue: 0.925),      // #CFE0EC
        inkTelemetry: Color(red: 0.576, green: 0.694, blue: 0.776),    // #93B1C6
        ruleHairline: Color(red: 0.608, green: 0.796, blue: 0.906).opacity(0.20),
        accent: Color(red: 0.204, green: 0.537, blue: 0.769),          // #3489C4
        keyWhiteTop: Color(red: 0.157, green: 0.255, blue: 0.345),     // #284158
        keyWhiteBottom: Color(red: 0.129, green: 0.216, blue: 0.294),  // #21374B
        keyWhiteBorder: Color(red: 0.204, green: 0.537, blue: 0.769),  // #3489C4
        keyChosenTop: Color(red: 0.125, green: 0.392, blue: 0.580),    // #206494
        keyChosenBottom: Color(red: 0.082, green: 0.275, blue: 0.420), // #15466B
        keyChosenBorder: Color(red: 0.220, green: 0.537, blue: 0.761), // #3889C2
        keyChosenSkirt: Color(red: 0.051, green: 0.173, blue: 0.271),  // #0D2C45
        keyChosenText: Color(red: 0.961, green: 0.984, blue: 1.000),   // #F5FBFF
        keyStoneText: Color(red: 0.576, green: 0.694, blue: 0.776),
        criticalCrimson: Color(red: 0.851, green: 0.325, blue: 0.310),
        allowsIntegrityErosion: true,
        bubbleOuterRadius: 12,
        bubbleInnerRadius: 4,
        usesEditorialSystemRow: false
    )

    static let gildedBurgundy = StoryPalette(
        chassisTop: Color(red: 0.988, green: 0.965, blue: 0.937),      // #FCF6EF
        chassisMid: Color(red: 0.957, green: 0.918, blue: 0.875),      // #F4EADF
        chassisBottom: Color(red: 0.922, green: 0.867, blue: 0.808),   // #EBDDCE
        windowTop: Color(red: 0.278, green: 0.133, blue: 0.169),       // #47222B
        windowBottom: Color(red: 0.196, green: 0.086, blue: 0.118),    // #32161E
        windowBorder: Color.white.opacity(0.24),
        windowSignal: Color(red: 0.925, green: 0.788, blue: 0.569),    // #ECC991 (champagne gold)
        wellBg: Color(red: 0.949, green: 0.910, blue: 0.871),          // #F2E8DE
        plateTop: Color(red: 1.000, green: 0.988, blue: 0.973),
        plateBottom: Color(red: 0.984, green: 0.957, blue: 0.925),
        plateBorder: Color(red: 0.875, green: 0.784, blue: 0.690),
        inkPrimary: Color(red: 0.165, green: 0.075, blue: 0.094),
        inkHistory: Color(red: 0.286, green: 0.165, blue: 0.184),
        inkTelemetry: Color(red: 0.451, green: 0.329, blue: 0.286),
        ruleHairline: Color(red: 0.863, green: 0.773, blue: 0.690),
        accent: Color(red: 0.620, green: 0.169, blue: 0.239),          // #9E2B3D
        keyWhiteTop: Color.white,
        keyWhiteBottom: Color(red: 0.984, green: 0.953, blue: 0.914),
        keyWhiteBorder: Color(red: 0.843, green: 0.729, blue: 0.608),
        keyChosenTop: Color(red: 0.678, green: 0.204, blue: 0.278),    // #AD3447
        keyChosenBottom: Color(red: 0.459, green: 0.114, blue: 0.173), // #751D2C
        keyChosenBorder: Color(red: 0.369, green: 0.082, blue: 0.129),
        keyChosenSkirt: Color(red: 0.278, green: 0.059, blue: 0.094),
        keyChosenText: Color(red: 1.000, green: 0.980, blue: 0.949),
        keyStoneText: Color(red: 0.451, green: 0.329, blue: 0.286),
        criticalCrimson: Color(red: 0.722, green: 0.180, blue: 0.165),
        allowsIntegrityErosion: false,
        bubbleOuterRadius: 18,
        bubbleInnerRadius: 6,
        usesEditorialSystemRow: true
    )

    static let gildedBurgundyNight = StoryPalette(
        chassisTop: Color(red: 0.114, green: 0.059, blue: 0.071),
        chassisMid: Color(red: 0.086, green: 0.043, blue: 0.055),
        chassisBottom: Color(red: 0.067, green: 0.031, blue: 0.043),
        windowTop: Color(red: 0.235, green: 0.110, blue: 0.141),
        windowBottom: Color(red: 0.165, green: 0.075, blue: 0.098),
        windowBorder: Color.white.opacity(0.22),
        windowSignal: Color(red: 0.941, green: 0.808, blue: 0.588),    // #F0CE96
        wellBg: Color(red: 0.086, green: 0.043, blue: 0.055),
        plateTop: Color(red: 0.235, green: 0.137, blue: 0.157),
        plateBottom: Color(red: 0.192, green: 0.106, blue: 0.125),
        plateBorder: Color(red: 0.941, green: 0.808, blue: 0.588).opacity(0.28),
        inkPrimary: Color(red: 0.988, green: 0.957, blue: 0.922),
        inkHistory: Color(red: 0.894, green: 0.835, blue: 0.788),
        inkTelemetry: Color(red: 0.780, green: 0.686, blue: 0.616),
        ruleHairline: Color(red: 0.941, green: 0.808, blue: 0.588).opacity(0.22),
        accent: Color(red: 0.824, green: 0.584, blue: 0.302),          // #D2954D
        keyWhiteTop: Color(red: 0.267, green: 0.153, blue: 0.176),
        keyWhiteBottom: Color(red: 0.216, green: 0.122, blue: 0.141),
        keyWhiteBorder: Color(red: 0.824, green: 0.584, blue: 0.302),
        keyChosenTop: Color(red: 0.667, green: 0.188, blue: 0.267),
        keyChosenBottom: Color(red: 0.459, green: 0.110, blue: 0.169),
        keyChosenBorder: Color(red: 0.824, green: 0.584, blue: 0.302),
        keyChosenSkirt: Color(red: 0.278, green: 0.059, blue: 0.094),
        keyChosenText: Color(red: 1.000, green: 0.976, blue: 0.945),
        keyStoneText: Color(red: 0.780, green: 0.686, blue: 0.616),
        criticalCrimson: Color(red: 0.851, green: 0.325, blue: 0.310),
        allowsIntegrityErosion: false,
        bubbleOuterRadius: 18,
        bubbleInnerRadius: 6,
        usesEditorialSystemRow: true
    )

    static let hospitalTeal = StoryPalette(
        chassisTop: Color(red: 0.925, green: 0.969, blue: 0.965),
        chassisMid: Color(red: 0.867, green: 0.933, blue: 0.929),
        chassisBottom: Color(red: 0.808, green: 0.894, blue: 0.886),
        windowTop: Color(red: 0.094, green: 0.239, blue: 0.255),       // #183D41
        windowBottom: Color(red: 0.059, green: 0.173, blue: 0.188),    // #0F2C30
        windowBorder: Color.white.opacity(0.22),
        windowSignal: Color(red: 0.494, green: 0.875, blue: 0.824),    // #7EDFD2
        wellBg: Color(red: 0.867, green: 0.925, blue: 0.922),
        plateTop: Color(red: 0.976, green: 0.996, blue: 0.992),
        plateBottom: Color(red: 0.933, green: 0.976, blue: 0.973),
        plateBorder: Color(red: 0.714, green: 0.847, blue: 0.835),
        inkPrimary: Color(red: 0.051, green: 0.145, blue: 0.157),
        inkHistory: Color(red: 0.129, green: 0.251, blue: 0.263),
        inkTelemetry: Color(red: 0.220, green: 0.369, blue: 0.380),
        ruleHairline: Color(red: 0.690, green: 0.824, blue: 0.812),
        accent: Color(red: 0.075, green: 0.459, blue: 0.451),          // #137573
        keyWhiteTop: Color.white,
        keyWhiteBottom: Color(red: 0.902, green: 0.965, blue: 0.961),
        keyWhiteBorder: Color(red: 0.596, green: 0.788, blue: 0.776),
        keyChosenTop: Color(red: 0.106, green: 0.514, blue: 0.502),    // #1B8380
        keyChosenBottom: Color(red: 0.063, green: 0.341, blue: 0.345), // #105758
        keyChosenBorder: Color(red: 0.043, green: 0.247, blue: 0.251),
        keyChosenSkirt: Color(red: 0.031, green: 0.176, blue: 0.180),
        keyChosenText: Color(red: 0.957, green: 0.996, blue: 0.992),
        keyStoneText: Color(red: 0.220, green: 0.369, blue: 0.380),
        criticalCrimson: Color(red: 0.722, green: 0.180, blue: 0.165),
        allowsIntegrityErosion: true,
        bubbleOuterRadius: 14,
        bubbleInnerRadius: 5,
        usesEditorialSystemRow: false
    )

    static let hospitalTealNight = StoryPalette(
        chassisTop: Color(red: 0.047, green: 0.106, blue: 0.114),
        chassisMid: Color(red: 0.035, green: 0.082, blue: 0.090),
        chassisBottom: Color(red: 0.024, green: 0.063, blue: 0.071),
        windowTop: Color(red: 0.082, green: 0.212, blue: 0.227),
        windowBottom: Color(red: 0.055, green: 0.153, blue: 0.169),
        windowBorder: Color.white.opacity(0.22),
        windowSignal: Color(red: 0.510, green: 0.890, blue: 0.835),
        wellBg: Color(red: 0.035, green: 0.082, blue: 0.090),
        plateTop: Color(red: 0.106, green: 0.235, blue: 0.247),
        plateBottom: Color(red: 0.086, green: 0.196, blue: 0.208),
        plateBorder: Color(red: 0.510, green: 0.890, blue: 0.835).opacity(0.28),
        inkPrimary: Color(red: 0.933, green: 0.988, blue: 0.984),
        inkHistory: Color(red: 0.788, green: 0.894, blue: 0.886),
        inkTelemetry: Color(red: 0.553, green: 0.729, blue: 0.722),
        ruleHairline: Color(red: 0.510, green: 0.890, blue: 0.835).opacity(0.20),
        accent: Color(red: 0.176, green: 0.678, blue: 0.643),
        keyWhiteTop: Color(red: 0.122, green: 0.263, blue: 0.275),
        keyWhiteBottom: Color(red: 0.094, green: 0.216, blue: 0.227),
        keyWhiteBorder: Color(red: 0.176, green: 0.678, blue: 0.643),
        keyChosenTop: Color(red: 0.114, green: 0.518, blue: 0.494),
        keyChosenBottom: Color(red: 0.071, green: 0.349, blue: 0.341),
        keyChosenBorder: Color(red: 0.231, green: 0.710, blue: 0.675),
        keyChosenSkirt: Color(red: 0.039, green: 0.184, blue: 0.184),
        keyChosenText: Color(red: 0.953, green: 0.996, blue: 0.992),
        keyStoneText: Color(red: 0.553, green: 0.729, blue: 0.722),
        criticalCrimson: Color(red: 0.851, green: 0.325, blue: 0.310),
        allowsIntegrityErosion: true,
        bubbleOuterRadius: 14,
        bubbleInnerRadius: 5,
        usesEditorialSystemRow: false
    )

    static let terminalEmerald = StoryPalette(
        chassisTop: Color(red: 0.929, green: 0.969, blue: 0.941),
        chassisMid: Color(red: 0.875, green: 0.933, blue: 0.894),
        chassisBottom: Color(red: 0.816, green: 0.894, blue: 0.843),
        windowTop: Color(red: 0.086, green: 0.188, blue: 0.141),       // #163024
        windowBottom: Color(red: 0.055, green: 0.133, blue: 0.098),    // #0E2219
        windowBorder: Color.white.opacity(0.22),
        windowSignal: Color(red: 0.431, green: 0.906, blue: 0.647),    // #6EE7A5
        wellBg: Color(red: 0.875, green: 0.925, blue: 0.894),
        plateTop: Color(red: 0.976, green: 0.996, blue: 0.984),
        plateBottom: Color(red: 0.937, green: 0.976, blue: 0.949),
        plateBorder: Color(red: 0.714, green: 0.835, blue: 0.757),
        inkPrimary: Color(red: 0.055, green: 0.133, blue: 0.094),
        inkHistory: Color(red: 0.129, green: 0.235, blue: 0.180),
        inkTelemetry: Color(red: 0.220, green: 0.349, blue: 0.278),
        ruleHairline: Color(red: 0.690, green: 0.816, blue: 0.737),
        accent: Color(red: 0.078, green: 0.467, blue: 0.298),          // #14774C
        keyWhiteTop: Color.white,
        keyWhiteBottom: Color(red: 0.906, green: 0.965, blue: 0.929),
        keyWhiteBorder: Color(red: 0.600, green: 0.784, blue: 0.671),
        keyChosenTop: Color(red: 0.102, green: 0.514, blue: 0.337),    // #1A8356
        keyChosenBottom: Color(red: 0.063, green: 0.341, blue: 0.220), // #105738
        keyChosenBorder: Color(red: 0.043, green: 0.247, blue: 0.161),
        keyChosenSkirt: Color(red: 0.031, green: 0.176, blue: 0.114),
        keyChosenText: Color(red: 0.957, green: 0.996, blue: 0.973),
        keyStoneText: Color(red: 0.220, green: 0.349, blue: 0.278),
        criticalCrimson: Color(red: 0.722, green: 0.180, blue: 0.165),
        allowsIntegrityErosion: true,
        bubbleOuterRadius: 12,
        bubbleInnerRadius: 4,
        usesEditorialSystemRow: false
    )

    static let terminalEmeraldNight = StoryPalette(
        chassisTop: Color(red: 0.047, green: 0.094, blue: 0.075),
        chassisMid: Color(red: 0.035, green: 0.075, blue: 0.059),
        chassisBottom: Color(red: 0.024, green: 0.055, blue: 0.043),
        windowTop: Color(red: 0.078, green: 0.173, blue: 0.129),
        windowBottom: Color(red: 0.051, green: 0.122, blue: 0.090),
        windowBorder: Color.white.opacity(0.22),
        windowSignal: Color(red: 0.431, green: 0.906, blue: 0.647),
        wellBg: Color(red: 0.035, green: 0.075, blue: 0.059),
        plateTop: Color(red: 0.098, green: 0.200, blue: 0.153),
        plateBottom: Color(red: 0.078, green: 0.165, blue: 0.125),
        plateBorder: Color(red: 0.431, green: 0.906, blue: 0.647).opacity(0.28),
        inkPrimary: Color(red: 0.933, green: 0.988, blue: 0.957),
        inkHistory: Color(red: 0.784, green: 0.894, blue: 0.831),
        inkTelemetry: Color(red: 0.545, green: 0.718, blue: 0.624),
        ruleHairline: Color(red: 0.431, green: 0.906, blue: 0.647).opacity(0.20),
        accent: Color(red: 0.180, green: 0.710, blue: 0.467),
        keyWhiteTop: Color(red: 0.114, green: 0.224, blue: 0.173),
        keyWhiteBottom: Color(red: 0.086, green: 0.184, blue: 0.141),
        keyWhiteBorder: Color(red: 0.180, green: 0.710, blue: 0.467),
        keyChosenTop: Color(red: 0.114, green: 0.529, blue: 0.345),
        keyChosenBottom: Color(red: 0.071, green: 0.357, blue: 0.227),
        keyChosenBorder: Color(red: 0.231, green: 0.745, blue: 0.506),
        keyChosenSkirt: Color(red: 0.039, green: 0.188, blue: 0.118),
        keyChosenText: Color(red: 0.953, green: 0.996, blue: 0.973),
        keyStoneText: Color(red: 0.545, green: 0.718, blue: 0.624),
        criticalCrimson: Color(red: 0.851, green: 0.325, blue: 0.310),
        allowsIntegrityErosion: true,
        bubbleOuterRadius: 12,
        bubbleInnerRadius: 4,
        usesEditorialSystemRow: false
    )

    static func isNightTime(date: Date = Date(), calendar: Calendar = .autoupdatingCurrent) -> Bool {
        let hour = calendar.component(.hour, from: date)
        return hour >= 19 || hour < 7
    }

    static func palette(for theme: StoryThemeID, isNight: Bool) -> StoryPalette {
        switch (theme, isNight) {
        case (.iceBlue, false): return .iceBlue
        case (.iceBlue, true): return .iceBlueNight
        case (.warmRose, false): return .warmRose
        case (.warmRose, true): return .warmRoseNight
        case (.gildedBurgundy, false): return .gildedBurgundy
        case (.gildedBurgundy, true): return .gildedBurgundyNight
        case (.hospitalTeal, false): return .hospitalTeal
        case (.hospitalTeal, true): return .hospitalTealNight
        case (.terminalEmerald, false): return .terminalEmerald
        case (.terminalEmerald, true): return .terminalEmeraldNight
        }
    }

    static func palette(for theme: StoryThemeID) -> StoryPalette {
        palette(for: theme, isNight: false)
    }
}

enum AppColors {
    static let inkPrimary = StoryPalette.iceBlue.inkPrimary
    static let criticalCrimson = StoryPalette.iceBlue.criticalCrimson
}

enum AppTypography {
    static func reply(style: ReplyFontStyle, size: CGFloat = 16) -> Font {
        switch style {
        case .plusJakarta:
            return safeCustomFont(name: "PlusJakartaSans-Regular", size: size)?.weight(.semibold)
                ?? .system(size: size, weight: .semibold)
        case .serif: return .system(size: size, weight: .semibold, design: .serif)
        case .sans: return .system(size: size, weight: .medium)
        case .mono: return .system(size: size, weight: .medium, design: .monospaced)
        default:
            guard let added = style.additionalFont else { return .system(size: size) }
            return safeCustomFont(name: added.postScriptName, size: size) ?? .system(size: size)
        }
    }

    static func narrative(style: AppFontStyle, size: CGFloat = 15, medium: Bool = false) -> Font {
        switch style {
        case .automatic, .editorial:
            let psName = medium ? "IBMPlexSerif-Medium" : "IBMPlexSerif-Regular"
            return safeCustomFont(name: psName, size: size) ?? .system(size: size, weight: medium ? .medium : .regular, design: .serif)
        case .typewriter:
            let psName = medium ? "CourierPrime-Bold" : "CourierPrime-Regular"
            return safeCustomFont(name: psName, size: size) ?? .system(size: size, weight: medium ? .bold : .regular, design: .monospaced)
        case .geometric:
            return spaceGrotesk(size: size, weight: medium ? .medium : .regular)
        default:
            guard let added = style.additionalFont else { return .system(size: size) }
            return safeCustomFont(name: added.postScriptName, size: size) ?? .system(size: size)
        }
    }

    static func control(style: AppFontStyle, size: CGFloat = 13.5, weight: Font.Weight = .semibold) -> Font {
        switch style {
        case .editorial, .geometric:
            return spaceGrotesk(size: size, weight: weight)
        case .typewriter:
            return safeCustomFont(name: "CourierPrime-Bold", size: size) ?? .system(size: size, weight: .bold, design: .monospaced)
        default:
            guard let added = style.additionalFont else { return .system(size: size, weight: weight) }
            return safeCustomFont(name: added.postScriptName, size: size)?.weight(weight) ?? .system(size: size, weight: weight)
        }
    }

    static func action(size: CGFloat = 13.5, weight: Font.Weight = .semibold) -> Font {
        safeCustomFont(name: "PlusJakartaSans-Regular", size: size)?.weight(weight)
            ?? .system(size: size, weight: weight)
    }

    static func telemetry(size: CGFloat = 12) -> Font {
        (safeCustomFont(name: "CourierPrime-Regular", size: size) ?? .system(size: size, design: .monospaced)).monospacedDigit()
    }

    private static func spaceGrotesk(size: CGFloat, weight: Font.Weight) -> Font {
        #if canImport(UIKit)
        if UIFont(name: "SpaceGrotesk-Light", size: size) != nil {
            return Font.custom("SpaceGrotesk-Light", size: size).weight(weight)
        }
        #endif
        return .system(size: size, weight: weight, design: .default)
    }

    private static func safeCustomFont(name: String, size: CGFloat) -> Font? {
        #if canImport(UIKit)
        if UIFont(name: name, size: size) != nil {
            return .custom(name, size: size)
        }
        #endif
        return nil
    }
}

struct LiquidSpringButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.968 : 1.0)
            .opacity(configuration.isPressed ? 0.88 : 1.0)
            .animation(
                reduceMotion ? nil : .spring(response: 0.22, dampingFraction: 0.72),
                value: configuration.isPressed
            )
    }
}

struct LiquidPrimaryButtonSurface: ViewModifier {
    let palette: StoryPalette
    var cornerRadius: CGFloat = 14
    var tintOverride: Color? = nil

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .background(
                Group {
                    if let tintOverride {
                        shape.fill(tintOverride)
                    } else {
                        shape.fill(
                            LinearGradient(
                                colors: [palette.keyChosenTop, palette.keyChosenBottom],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    }
                }
            )
            .overlay(
                shape.strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(0.36), .white.opacity(0.08)],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 1
                )
            )
            .shadow(color: .black.opacity(0.20), radius: 7, y: 3.5)
            .contentShape(shape)
    }
}

struct LiquidSecondaryButtonSurface: ViewModifier {
    let palette: StoryPalette
    var cornerRadius: CGFloat = 14

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .background(
                shape.fill(
                    LinearGradient(
                        colors: [palette.keyWhiteTop.opacity(0.88), palette.keyWhiteBottom.opacity(0.68)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            )
            .overlay(
                shape.strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(0.36), palette.keyWhiteBorder.opacity(0.38)],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 1
                )
            )
            .shadow(color: .black.opacity(0.10), radius: 5, y: 2)
            .contentShape(shape)
    }
}

struct LiquidCardSurface: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    let palette: StoryPalette
    var cornerRadius: CGFloat = 20
    var accentOverride: Color? = nil

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        let borderAccent = accentOverride ?? palette.accent
        content
            .background {
                if reduceTransparency {
                    shape.fill(
                        LinearGradient(
                            colors: [palette.plateTop, palette.plateBottom],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                } else {
                    ZStack {
                        shape.fill(.thinMaterial)
                        shape.fill(
                            LinearGradient(
                                colors: [palette.plateTop.opacity(0.76), palette.plateBottom.opacity(0.64)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    }
                }
            }
            .overlay(
                shape.strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(0.42), borderAccent.opacity(0.36), .white.opacity(0.14)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.05
                )
            )
            .shadow(color: .black.opacity(0.16), radius: 12, y: 5)
    }
}

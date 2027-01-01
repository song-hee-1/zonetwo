#if canImport(SwiftUI)
import SwiftUI

/// ZoneTwo Design System v1.1 Tokens (Unified across iOS & watchOS).
/// Visual grammar: 1 hero element per screen, pure neutral canvas (#F5F5F7 iOS / #000000 OLED Watch),
/// and strictly 2 brand accents: Zone 2 Emerald + Heart Coral.
public enum DS {
    public enum Color {
        public static let canvas     = SwiftUI.Color(hex: 0xF5F5F7)
        public static let surface    = SwiftUI.Color.white
        public static let oled       = SwiftUI.Color.black
        public static let ink1       = SwiftUI.Color(hex: 0x111113)
        public static let ink2       = SwiftUI.Color(hex: 0x52525B)
        public static let ink3       = SwiftUI.Color(hex: 0x8E8E93)
        public static let hairline   = SwiftUI.Color(hex: 0x111113).opacity(0.07)

        public static let zone1      = SwiftUI.Color(hex: 0x60A5FA)
        public static let zone2iOS   = SwiftUI.Color(hex: 0x18B572)
        public static let zone2Watch = SwiftUI.Color(hex: 0x2BD498)
        public static let zone3      = SwiftUI.Color(hex: 0xF59E0B)
        public static let zone4      = SwiftUI.Color(hex: 0xF97316)
        public static let zone5      = SwiftUI.Color(hex: 0xEF4444)
        public static let heartLight = SwiftUI.Color(hex: 0xFF3E6C)
        public static let heartWatch = SwiftUI.Color(hex: 0xFF4F79)

        public static func forZone(_ zone: HeartRateZone, isWatch: Bool = false) -> SwiftUI.Color {
            switch zone {
            case .zone1: return zone1
            case .zone2: return isWatch ? zone2Watch : zone2iOS
            case .zone3: return zone3
            case .zone4: return isWatch ? zone5 : zone4
            case .zone5: return zone5
            }
        }
    }

    public enum Typography {
        public static let watchBPM: Font    = .system(size: 68, weight: .bold).monospacedDigit()
        public static let watchMeta: Font   = .system(size: 12.5, weight: .semibold).monospacedDigit()
        public static let watchLabel: Font  = .system(size: 13.5, weight: .bold).monospacedDigit()
        public static let iosHero: Font     = .system(size: 46, weight: .heavy).monospacedDigit()
        public static let stepperHero: Font = .system(size: 36, weight: .heavy).monospacedDigit()
        public static let pageTitle: Font   = .system(size: 34, weight: .heavy)
        public static let sheetTitle: Font  = .system(size: 20, weight: .bold)
        public static let body: Font        = .system(size: 16, weight: .semibold)
        public static let caption: Font     = .system(size: 13.5, weight: .semibold)
        public static let subtext: Font     = .system(size: 13, weight: .regular)
    }

    public enum Space {
        public static let xs: CGFloat  = 4
        public static let sm: CGFloat  = 8
        public static let md: CGFloat  = 14
        public static let lg: CGFloat  = 18
        public static let xl: CGFloat  = 22
        public static let xxl: CGFloat = 28
    }

    public enum Radius {
        public static let chip: CGFloat      = 10
        public static let control: CGFloat   = 14
        public static let watchTile: CGFloat = 16
        public static let card: CGFloat      = 22
        public static let sheet: CGFloat     = 26
    }
}

public extension SwiftUI.Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}
#endif

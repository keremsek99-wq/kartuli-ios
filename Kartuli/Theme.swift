import SwiftUI
import UIKit
import CoreText

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}

enum Palette {
    static let night = Color(hex: 0x15101A)
    static let cellar = Color(hex: 0x211A28)
    static let raised = Color(hex: 0x2C2334)
    static let line = Color(hex: 0x3A3044)
    static let edge = Color(hex: 0x4A3D55)
    static let deep = Color(hex: 0x0C080F)
    static let text = Color(hex: 0xF4EEF0)
    static let muted = Color(hex: 0xB9ADBD)
    static let locked = Color(hex: 0x74677A)

    static let amber = Color(hex: 0xF0B23E)
    static let amberEdge = Color(hex: 0xB07A14)
    static let amberLight = Color(hex: 0xF7C96B)
    static let vine = Color(hex: 0x4CC38A)
    static let vineEdge = Color(hex: 0x2C8F60)
    static let pomegranate = Color(hex: 0xF0627E)
    static let pomegranateEdge = Color(hex: 0xB33A56)
    static let sky = Color(hex: 0x62B0FF)
    static let skyEdge = Color(hex: 0x2F78C4)
    static let violet = Color(hex: 0xA58BFF)
    static let violetEdge = Color(hex: 0x6B52C9)
}

enum Typo {
    static let georgianName = "NotoSerifGeorgian-Regular"
    static let displayName = "SpaceGrotesk-Light"

    /// Both bundled fonts are variable; the weight axis is set explicitly so the result does not depend on trait matching.
    static func descriptor(_ name: String, weight: CGFloat) -> UIFontDescriptor {
        let weightAxis = 2_003_265_652 // 'wght'
        let variation = UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String)
        return UIFontDescriptor(fontAttributes: [.name: name, variation: [weightAxis: weight]])
    }

    static func georgian(_ size: CGFloat, weight: CGFloat = 700) -> Font {
        Font(UIFont(descriptor: descriptor(georgianName, weight: weight), size: size) as CTFont)
    }

    static func display(_ size: CGFloat, weight: CGFloat = 700) -> Font {
        Font(UIFont(descriptor: descriptor(displayName, weight: weight), size: size) as CTFont)
    }

    static func label(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight)
    }
}

enum Haptic {
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func good() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func bad() { UINotificationFeedbackGenerator().notificationOccurred(.error) }
}

/// Screens here do not scroll, so the tall fixed pieces shrink on shorter phones.
/// 1 on a 6.3-inch phone and larger, down to 0.72 on the smallest one iOS 17 runs on.
enum Fit {
    static let scale: CGFloat = min(1, max(0.72, UIScreen.main.bounds.height / 874))

    static func height(_ value: CGFloat) -> CGFloat { (value * scale).rounded() }
}

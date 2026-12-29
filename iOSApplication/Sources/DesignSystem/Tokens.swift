#if canImport(UIKit)
import SwiftUI
import UIKit
import Domain

// MARK: - Spacing

public enum KWSpacing {
    public static let xs: CGFloat = 8
    public static let s:  CGFloat = 12
    public static let m:  CGFloat = 16
    public static let l:  CGFloat = 24
    public static let xl: CGFloat = 32
    public static let pageMargin: CGFloat = 20
    public static let tapTarget: CGFloat = 44
}

// MARK: - Aspect ratios

public enum KWAspect {
    public static let hero:    CGFloat = 4.0 / 3.0
    public static let place:   CGFloat = 3.0 / 2.0
    public static let story:   CGFloat = 3.0 / 2.0
    public static let plan:    CGFloat = 16.0 / 9.0
    public static let banner:  CGFloat = 2.0 / 1.0
}

// MARK: - Colors

/// Single color source for the whole app. View code must not declare hex values
/// (spec §07). Each token resolves to a UIColor that picks light or dark by
/// trait collection, then wraps as a SwiftUI Color.
public enum KWColor {
    public static let paper          = dynamic(light: 0xFAF8F3, dark: 0x151A19)
    public static let surface        = dynamic(light: 0xFFFFFF, dark: 0x1F2624)
    public static let ink            = dynamic(light: 0x222B29, dark: 0xF2EEE6)
    public static let inkSecondary   = dynamic(light: 0x5A6461, dark: 0xB4BCB8)
    public static let vermilion      = dynamic(light: 0xA43E35, dark: 0xE58A7F)
    public static let moss           = dynamic(light: 0x446653, dark: 0x9CC3AA)

    public static let categoryFood     = dynamic(light: 0xF5D7A8, dark: 0x4A3A1E)
    public static let categoryShopping = dynamic(light: 0xCDE2C9, dark: 0x2C4030)
    public static let categorySights   = dynamic(light: 0xBCE0E1, dark: 0x234042)
    public static let categoryStays    = dynamic(light: 0xF8E8A8, dark: 0x454020)
    public static let categoryEvents   = dynamic(light: 0xF2C4BE, dark: 0x4B2F2B)

    /// PlaceCategory tint for a face. Content on top must stay `ink`.
    public static func tile(for category: PlaceCategory) -> Color {
        switch category {
        case .food:     categoryFood
        case .shopping: categoryShopping
        case .sights:   categorySights
        case .stays:    categoryStays
        case .events:   categoryEvents
        }
    }
}

// MARK: - Private helpers

private func dynamic(light: UInt32, dark: UInt32) -> Color {
    Color(UIColor { trait in
        trait.userInterfaceStyle == .dark ? UIColor(rgb: dark) : UIColor(rgb: light)
    })
}

private extension UIColor {
    convenience init(rgb: UInt32) {
        let r = CGFloat((rgb >> 16) & 0xFF) / 255.0
        let g = CGFloat((rgb >>  8) & 0xFF) / 255.0
        let b = CGFloat( rgb        & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: 1.0)
    }
}
#endif

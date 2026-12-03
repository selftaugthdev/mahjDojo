import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

public enum MahjColor {
    public static let forest = Color(red: 49/255, green: 87/255, blue: 68/255)
    public static let sage = Color(red: 168/255, green: 187/255, blue: 161/255)
    public static let ivory = Color(red: 255/255, green: 249/255, blue: 239/255)
    public static let rose = Color(red: 189/255, green: 135/255, blue: 147/255)
    public static let gold = Color(red: 197/255, green: 161/255, blue: 106/255)
    public static let charcoal = Color(red: 38/255, green: 53/255, blue: 45/255)

    public static let background = Color(light: ivory, dark: charcoal)
    public static let surface = Color(light: .white, dark: forest.opacity(0.52))
    public static let primary = Color(light: forest, dark: sage)
    public static let secondaryText = Color(light: charcoal.opacity(0.72), dark: ivory.opacity(0.76))
}

public extension Color {
    init(light: Color, dark: Color) {
#if canImport(UIKit)
        self.init(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light)
        })
#elseif canImport(AppKit)
        self.init(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? NSColor(dark) : NSColor(light)
        })
#endif
    }
}

public enum MahjSpacing {
    public static let xSmall: CGFloat = 4
    public static let small: CGFloat = 8
    public static let medium: CGFloat = 16
    public static let large: CGFloat = 24
    public static let xLarge: CGFloat = 32
}

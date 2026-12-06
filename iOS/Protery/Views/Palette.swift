import SwiftUI

/// The ring's colours, tuned separately for light and dark. Calories and
/// protein must never be mistaken for the red that means "over".
enum Palette {
    static let calories = dynamic(light: 0xE8A200, dark: 0xFFC21A)
    static let protein = dynamic(light: 0x1F7AE0, dark: 0x4DA3FF)
    static let over = dynamic(light: 0xE0322B, dark: 0xFF453A)

    private static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
    }
}

private extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255,
                  alpha: 1)
    }
}

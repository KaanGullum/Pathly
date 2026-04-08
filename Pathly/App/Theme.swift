import SwiftUI

enum PathlyTheme {
    static let accent = Color(red: 0.11, green: 0.59, blue: 0.58)
    static let accentSoft = Color(red: 0.84, green: 0.95, blue: 0.93)
    static let ink = Color(red: 0.11, green: 0.16, blue: 0.24)
    static let backgroundTop = Color(red: 0.97, green: 0.99, blue: 1.0)
    static let backgroundBottom = Color(red: 0.92, green: 0.97, blue: 0.97)
    static let cardBorder = Color(red: 0.83, green: 0.9, blue: 0.91)
    static let heroGradient = LinearGradient(
        colors: [
            Color(red: 0.09, green: 0.22, blue: 0.37),
            Color(red: 0.11, green: 0.58, blue: 0.58)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static func subjectColor(named colorName: String?) -> Color {
        switch colorName?.lowercased() {
        case "lagoon":
            return Color(red: 0.15, green: 0.6, blue: 0.65)
        case "sunset":
            return Color(red: 0.91, green: 0.48, blue: 0.31)
        case "orchard":
            return Color(red: 0.46, green: 0.67, blue: 0.31)
        case "cobalt":
            return Color(red: 0.24, green: 0.42, blue: 0.8)
        case "rose":
            return Color(red: 0.86, green: 0.39, blue: 0.55)
        default:
            return accent
        }
    }

    static let subjectPalette = [
        "Lagoon",
        "Sunset",
        "Orchard",
        "Cobalt",
        "Rose"
    ]
}

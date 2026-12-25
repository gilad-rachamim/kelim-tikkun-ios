import SwiftUI

enum Theme {
    static func rgb(_ hex: Int) -> Color {
        Color(red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
    }
    static let velvet = rgb(0x123C44)
    static let parchment = rgb(0xF3E7C9)
    static let ink = rgb(0x1E1812)
    static let walnut = rgb(0x6B3F22)
    static let walnutDark = rgb(0x3B2112)
    static let silver = rgb(0xD5DBE0)
    static let record = rgb(0xA8262F)
}

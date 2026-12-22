import SwiftUI

enum NoorTheme {
    static let ink = Color(hex: 0x10231C)
    static let inkSoft = Color(hex: 0x62716A)
    static let pine = Color(hex: 0x0F5C4B)
    static let emerald = Color(hex: 0x1C8C72)
    static let mint = Color(hex: 0xE3F2EC)
    static let gold = Color(hex: 0xC99534)
    static let goldSoft = Color(hex: 0xF7E9C8)
    static let coral = Color(hex: 0xD96C5A)
    static let coralSoft = Color(hex: 0xFBE9E5)
    static let canvas = Color(hex: 0xF6F1E7)
    static let paper = Color(hex: 0xFCFAF6)
    static let card = Color.white
    static let line = Color(hex: 0xE8E2D6)
    static let lavender = Color(hex: 0x7468C4)
    static let sky = Color(hex: 0x4786B8)
    static let rose = Color(hex: 0xC774A4)
    static let teal = Color(hex: 0x2F9E8F)
}

extension Color {
    init(hex: UInt, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }
}

struct NoorBackground: View {
    var body: some View {
        LinearGradient(
            colors: [Color(hex: 0xF6F1E7), Color(hex: 0xFBF8F2), Color(hex: 0xEEF4EF)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }
}

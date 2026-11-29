import SwiftUI

/// One of the color families a face is drawn in. The values match the web app's.
struct Tint: Sendable {
    let deep: Color
    let light: Color
    /// Text on a lit (white) tile.
    let ink: Color

    static func named(_ id: String) -> Tint { all[id] ?? all["periwinkle"]! }

    private static let all: [String: Tint] = [
        "periwinkle": Tint(deep: 0x4A46D2, light: 0x8286F4, ink: 0x2A278F),
        "indigo": Tint(deep: 0x2F2A9C, light: 0x6366F1, ink: 0x211D73),
        "sky": Tint(deep: 0x1F6FC9, light: 0x62B0F0, ink: 0x114480),
        "teal": Tint(deep: 0x17746D, light: 0x45ADA0, ink: 0x0E4D48),
        "forest": Tint(deep: 0x2D7A4B, light: 0x6CBB85, ink: 0x17472B),
        "amber": Tint(deep: 0xB8650A, light: 0xE7A03C, ink: 0x6E3F04),
        "coral": Tint(deep: 0xCF4F3F, light: 0xF2907C, ink: 0x7C261B),
        "rose": Tint(deep: 0xB83F66, light: 0xE88AA4, ink: 0x771B3A),
        "plum": Tint(deep: 0x7A3AA8, light: 0xB684DD, ink: 0x45206A),
        "sand": Tint(deep: 0x8A7253, light: 0xBFA682, ink: 0x57472F),
        "graphite": Tint(deep: 0x26272F, light: 0x4B4E5C, ink: 0x1C1C1E),
        "midnight": Tint(deep: 0x0C1438, light: 0x2F4AA0, ink: 0x0B1230),
    ]

    private init(deep: UInt32, light: UInt32, ink: UInt32) {
        self.deep = Color(hex: deep)
        self.light = Color(hex: light)
        self.ink = Color(hex: ink)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

/// The face's wallpaper: its color from light to deep, with a soft glow in one corner.
struct Wallpaper: View {
    let tint: Tint

    var body: some View {
        ZStack {
            LinearGradient(colors: [tint.light, tint.deep], startPoint: .topLeading, endPoint: .bottomTrailing)
            RadialGradient(colors: [.white.opacity(0.22), .clear], center: .topLeading, startRadius: 0, endRadius: 900)
            RadialGradient(colors: [.black.opacity(0.28), .clear], center: .bottomTrailing, startRadius: 0, endRadius: 1100)
        }
        .ignoresSafeArea()
    }
}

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

/// The face's wallpaper: its color from light to deep, with the chosen pattern over it.
/// The patterns follow the web app's, drawn natively.
struct Wallpaper: View {
    let tint: Tint
    var pattern: String = "plain"

    private static let navy = Color(red: 0, green: 0, blue: 40.0 / 255)

    var body: some View {
        ZStack {
            base
            layer
        }
        .clipped()
    }

    @ViewBuilder
    private var base: some View {
        switch pattern {
        case "aurora":
            tint.deep.overlay(Color(hex: 0x05061A).opacity(0.38))
        case "dusk":
            LinearGradient(stops: [.init(color: tint.deep.mix(Color(hex: 0x05061A), 0.3), location: 0), .init(color: tint.deep, location: 0.42), .init(color: tint.light, location: 1)], startPoint: .top, endPoint: .bottom)
        case "glow":
            RadialGradient(colors: [tint.light, tint.deep], center: UnitPoint(x: 0.5, y: 0.42), startRadius: 0, endRadius: 1150)
        case "mesh", "dots":
            tint.deep
        case "contours":
            tint.deep.overlay(Color(hex: 0x05061A).opacity(0.18))
        case "carbon":
            Color(hex: 0x0D0E10)
        default:
            LinearGradient(colors: [tint.light, tint.deep], startPoint: UnitPoint(x: 0.2, y: 0), endPoint: UnitPoint(x: 0.8, y: 1))
        }
    }

    @ViewBuilder
    private var layer: some View {
        switch pattern {
        case "silk":
            sheen([(0.04, .clear), (0.20, .white.opacity(0.17)), (0.36, .clear), (0.52, Self.navy.opacity(0.16)), (0.66, .clear), (0.84, .white.opacity(0.11)), (1, .clear)])
        case "folds":
            sheen([(0, .white.opacity(0.2)), (0.22, .clear), (0.36, Self.navy.opacity(0.3)), (0.48, .clear), (0.62, .white.opacity(0.16)), (0.76, .clear), (1, Self.navy.opacity(0.32))])
        case "aurora":
            ZStack {
                blob(tint.light, x: 0.16, y: 0.12, radius: 760)
                blob(tint.light.opacity(0.8), x: 0.88, y: 0.2, radius: 700)
                blob(tint.deep, x: 0.6, y: 1.08, radius: 900)
            }
        case "orbs":
            ZStack {
                blob(tint.light.opacity(0.7), x: 0.18, y: 0.22, radius: 720)
                blob(tint.deep.opacity(0.85), x: 0.86, y: 0.78, radius: 820)
                blob(.white.opacity(0.14), x: 0.66, y: 0.06, radius: 460)
            }
        case "dusk":
            blob(tint.light, x: 0.5, y: 1, radius: 900)
        case "mesh":
            ZStack {
                blob(tint.light, x: 0.12, y: 0.08, radius: 800)
                blob(.white.opacity(0.26), x: 0.92, y: 0, radius: 640)
                blob(Self.navy.opacity(0.42), x: 0.88, y: 1.04, radius: 820)
            }
        case "prism":
            ZStack {
                AngularGradient(colors: [tint.deep, tint.deep, tint.light, tint.light.mix(.white, 0.2), tint.light, tint.deep, tint.deep], center: UnitPoint(x: 0.5, y: 1.25), angle: .degrees(160))
                blob(.white.opacity(0.16), x: 0.5, y: 0, radius: 900)
            }
        case "waves":
            Canvas { context, size in
                for i in 0..<30 {
                    let y = size.height * (0.15 + Double(i) * 0.025)
                    let reach = size.height * (0.09 + Double(i) * 0.004)
                    var path = Path()
                    path.move(to: CGPoint(x: -50, y: y))
                    path.addCurve(to: CGPoint(x: size.width * 0.58, y: y - reach * 0.2), control1: CGPoint(x: size.width * 0.2, y: y - reach), control2: CGPoint(x: size.width * 0.38, y: y + reach))
                    path.addCurve(to: CGPoint(x: size.width + 50, y: y + reach * 0.35), control1: CGPoint(x: size.width * 0.75, y: y - reach * 1.2), control2: CGPoint(x: size.width * 0.9, y: y - reach))
                    let strength = 0.10 + 0.26 * (1 - abs(Double(i) - 15) / 15)
                    context.stroke(path, with: .color(.white.opacity(strength)), lineWidth: 1.6)
                }
            }
        case "contours":
            ZStack {
                blob(tint.light, x: 0.76, y: 0.22, radius: 900)
                Canvas { context, size in
                    var radius = size.width * 0.03
                    for i in 0..<22 {
                        let rect = CGRect(x: size.width * 0.75 - radius, y: size.height * 0.25 - radius * 0.62, width: radius * 2, height: radius * 1.24)
                        context.stroke(Path(ellipseIn: rect), with: .color(.white.opacity(0.34 - Double(i) * 0.008)), lineWidth: 1.2)
                        radius += size.width * (0.025 + Double(i % 4) * 0.008)
                    }
                }
            }
        case "dots":
            ZStack {
                Canvas { context, size in
                    let step: CGFloat = 22
                    var y: CGFloat = step / 2
                    while y < size.height {
                        var x: CGFloat = step / 2
                        while x < size.width {
                            context.fill(Path(ellipseIn: CGRect(x: x - 1.4, y: y - 1.4, width: 2.8, height: 2.8)), with: .color(.white.opacity(0.34)))
                            x += step
                        }
                        y += step
                    }
                }
                RadialGradient(colors: [.clear, Self.navy.opacity(0.35)], center: .center, startRadius: 300, endRadius: 1200)
            }
        case "carbon":
            ZStack {
                // A 2x2 twill: each stretch of tow is lit along its length.
                Canvas { context, size in
                    let cell: CGFloat = 9
                    let columns = Int(size.width / cell) + 5
                    let rows = Int(size.height / cell) + 5
                    for row in -2..<rows {
                        for column in -2..<columns {
                            let phase = ((column - row) % 4 + 4) % 4
                            guard phase == 0 || phase == 2 else { continue }
                            let warp = phase == 0
                            let rect = warp
                                ? CGRect(x: CGFloat(column) * cell + 0.5, y: CGFloat(row) * cell + 0.5, width: cell - 1, height: cell * 2 - 1)
                                : CGRect(x: CGFloat(column) * cell + 0.5, y: CGFloat(row) * cell + 0.5, width: cell * 2 - 1, height: cell - 1)
                            let lit = warp ? Color(hex: 0x4B4E56) : Color(hex: 0x2A2C31)
                            let dim = warp ? Color(hex: 0x1B1C1F) : Color(hex: 0x131416)
                            let gradient = Gradient(stops: [.init(color: dim, location: 0), .init(color: lit, location: 0.5), .init(color: dim, location: 1)])
                            let start = CGPoint(x: rect.minX, y: rect.minY)
                            let end = warp ? CGPoint(x: rect.minX, y: rect.maxY) : CGPoint(x: rect.maxX, y: rect.minY)
                            context.fill(Path(roundedRect: rect, cornerRadius: 1.5), with: .linearGradient(gradient, startPoint: start, endPoint: end))
                        }
                    }
                }
                tint.deep.opacity(0.45).blendMode(.color)
                sheen([(0.18, .clear), (0.40, .white.opacity(0.1)), (0.52, .white.opacity(0.02)), (0.68, .clear)])
                RadialGradient(colors: [.clear, .black.opacity(0.45)], center: UnitPoint(x: 0.5, y: 0.4), startRadius: 500, endRadius: 1300)
            }
        default:
            EmptyView()
        }
    }

    /// Bands of light and shade lying across the screen at a slant.
    private func sheen(_ stops: [(Double, Color)]) -> some View {
        LinearGradient(stops: stops.map { .init(color: $0.1, location: $0.0) }, startPoint: UnitPoint(x: 0, y: 0.3), endPoint: UnitPoint(x: 1, y: 0.7))
    }

    /// A soft light with no visible edge.
    private func blob(_ color: Color, x: Double, y: Double, radius: CGFloat) -> some View {
        RadialGradient(colors: [color, color.opacity(0)], center: UnitPoint(x: x, y: y), startRadius: 0, endRadius: radius)
    }
}

extension Color {
    /// This color with some of another stirred in.
    func mix(_ other: Color, _ amount: Double) -> Color {
        let a = UIColor(self), b = UIColor(other)
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        a.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        b.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        let t = CGFloat(amount)
        return Color(red: Double(r1 + (r2 - r1) * t), green: Double(g1 + (g2 - g1) * t), blue: Double(b1 + (b2 - b1) * t))
    }
}

/// A wallpaper in miniature: drawn at screen size and scaled down, so its pattern looks as
/// it will on the wall rather than being cropped to a corner of it.
struct WallpaperThumbnail: View {
    let tint: Tint
    var pattern: String = "plain"
    let width: CGFloat

    var body: some View {
        let scale = width / 1920
        Wallpaper(tint: tint, pattern: pattern)
            .frame(width: 1920, height: 1080)
            .scaleEffect(scale, anchor: .topLeading)
            .frame(width: width, height: 1080 * scale, alignment: .topLeading)
            .clipped()
    }
}

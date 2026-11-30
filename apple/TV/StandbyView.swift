import SwiftUI

/// The standby faces the TV can draw. The ids are the web app's, so the choice is shared.
enum StandbyFace: String, CaseIterable {
    case digital, numerals, art, night

    var title: String {
        switch self {
        case .digital: return "Digital"
        case .numerals: return "Analog"
        case .art: return "Art"
        case .night: return "Night"
        }
    }

    /// The face to draw for whatever is chosen: one of ours, or Digital for a face only the
    /// web app has.
    static func resolve(_ id: String?) -> StandbyFace { StandbyFace(rawValue: id ?? "") ?? .digital }
}

/// What is shown when nobody is using the screen.
///
/// A press brings the home back. Left and right change the face; on the Art face, up and
/// down turn through the paintings. Hold for the standby options.
struct StandbyView: View {
    @Environment(AppModel.self) private var model
    let layout: BoardLayout
    @FocusState private var hasFocus: Bool
    @State private var showingOptions = false
    @State private var artStep = 0

    var body: some View {
        let face = StandbyFace.resolve(layout.standby.active)
        TimelineView(.periodic(from: .now, by: 1)) { moment in
            ZStack {
                switch face {
                case .digital: DigitalFace(date: moment.date, layout: layout)
                case .numerals: AnalogFace(date: moment.date, tint: Tint.named(layout.faces.first?.tint ?? "periwinkle"))
                case .art: ArtFace(date: moment.date, layout: layout, step: artStep)
                case .night: NightFace(date: moment.date, hour24: layout.clock24 ?? false)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.black)
            .ignoresSafeArea()
        }
        .focusable()
        .focused($hasFocus)
        .focusEffectDisabled()
        .onAppear { hasFocus = true }
        .onTapGesture { model.touch() }
        .onLongPressGesture(minimumDuration: 0.5) { showingOptions = true }
        .onPlayPauseCommand { model.touch() }
        .onMoveCommand { direction in
            switch direction {
            case .left: change(face, by: -1)
            case .right: change(face, by: 1)
            case .up: if face == .art { artStep -= 1 }
            case .down: if face == .art { artStep += 1 }
            @unknown default: break
            }
        }
        .fullScreenCover(isPresented: $showingOptions) {
            NavigationStack { StandbyOptions() }
                .presentationBackground { SettingsBackdrop() }
        }
    }

    private func change(_ face: StandbyFace, by step: Int) {
        let faces = StandbyFace.allCases
        let index = faces.firstIndex(of: face) ?? 0
        let next = faces[(index + step + faces.count) % faces.count]
        model.editStandby { $0["active"] = next.rawValue }
    }
}

/// Shifts its content a little each minute so nothing burns into the panel.
private struct Drift: ViewModifier {
    let date: Date

    func body(content: Content) -> some View {
        let minute = Calendar.current.component(.minute, from: date)
        content.offset(x: CGFloat((minute * 7) % 41 - 20), y: CGFloat((minute * 5) % 31 - 15))
    }
}

private struct DigitalFace: View {
    @Environment(AppModel.self) private var model
    let date: Date
    let layout: BoardLayout

    var body: some View {
        ZStack {
            RadialGradient(colors: [Color(hex: 0x1A2033), .black], center: .top, startRadius: 0, endRadius: 1300)
            VStack(spacing: 10) {
                Text(Format.time(date, hour24: layout.clock24 ?? false))
                    .font(.system(size: 330, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                Text(Format.longDate(date))
                    .font(.system(size: 44, weight: .medium))
                    .foregroundStyle(.white.opacity(0.75))
                if let weather = model.home.live(layout.context.weather) {
                    Label {
                        Text("\(Format.degrees(weather.attributes["temperature"])) \(Format.condition(weather.state))")
                    } icon: {
                        Image(systemName: Format.weatherSymbol(weather.state)).symbolRenderingMode(.multicolor)
                    }
                    .font(.system(size: 36, weight: .medium))
                    .foregroundStyle(.white.opacity(0.75))
                    .padding(.top, 26)
                }
            }
            .modifier(Drift(date: date))
        }
    }
}

/// A large dial with four numerals, in the home's color.
private struct AnalogFace: View {
    let date: Date
    let tint: Tint

    var body: some View {
        ZStack {
            RadialGradient(colors: [tint.light, tint.deep], center: UnitPoint(x: 0.5, y: 0.45), startRadius: 0, endRadius: 1100)
            Canvas { context, size in
                let side = min(size.width, size.height) * 0.92
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let radius = side / 2
                func point(_ turn: Double, _ reach: Double) -> CGPoint {
                    let angle = turn * 2 * .pi - .pi / 2
                    return CGPoint(x: center.x + cos(angle) * radius * reach, y: center.y + sin(angle) * radius * reach)
                }
                func line(_ turn: Double, from: Double, to: Double, width: CGFloat, color: Color = .white) {
                    var path = Path()
                    path.move(to: point(turn, from))
                    path.addLine(to: point(turn, to))
                    context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
                }
                for (hour, text) in [(0, "12"), (3, "3"), (6, "6"), (9, "9")] {
                    context.draw(Text(text).font(.system(size: side * 0.27, weight: .bold, design: .rounded)).foregroundStyle(tint.ink.opacity(0.85)), at: point(Double(hour) / 12, 0.66))
                }
                for hour in 0..<12 where hour % 3 != 0 {
                    line(Double(hour) / 12, from: 0.9, to: 0.98, width: side * 0.012, color: .white.opacity(0.7))
                }
                let calendar = Calendar.current
                let second = Double(calendar.component(.second, from: date))
                let minute = Double(calendar.component(.minute, from: date)) + second / 60
                let hour = Double(calendar.component(.hour, from: date) % 12) + minute / 60
                line(hour / 12, from: 0, to: 0.48, width: side * 0.045)
                line(minute / 60, from: 0, to: 0.8, width: side * 0.035)
                line(second / 60, from: -0.16, to: 0.88, width: side * 0.006)
                context.fill(Path(ellipseIn: CGRect(x: center.x - side * 0.02, y: center.y - side * 0.02, width: side * 0.04, height: side * 0.04)), with: .color(.white))
            }
            .modifier(Drift(date: date))
        }
    }
}

/// Thin red figures on black, for a dark room.
private struct NightFace: View {
    let date: Date
    let hour24: Bool

    var body: some View {
        Text(Format.time(date, hour24: hour24))
            .font(.system(size: 300, weight: .thin, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(Color(red: 0.75, green: 0.1, blue: 0.1))
            .modifier(Drift(date: date))
    }
}

/// A painting from the museum, one at a time, with its title and the clock.
private struct ArtFace: View {
    @Environment(AppModel.self) private var model
    let date: Date
    let layout: BoardLayout
    let step: Int

    @State private var works: [Artwork] = []
    @State private var loaded: [String: UIImage] = [:]

    private var options: [String: String] { layout.standby.faces["art"]?.options ?? [:] }
    private var changeEvery: Double {
        switch options["every"] {
        case "1-min": return 60
        case "10-min": return 600
        case "1-hour": return 3600
        default: return 180
        }
    }

    var body: some View {
        let collection = layout.standby.artCollection
        let index = works.isEmpty ? 0 : ((Int(date.timeIntervalSince1970 / changeEvery) + step) % works.count + works.count) % works.count
        let work = works.isEmpty ? nil : works[index]
        let picture = work.flatMap { loaded[$0.image] }
        let full = options["size"] == "full-screen"
        GeometryReader { screen in
            ZStack(alignment: .bottom) {
                Color.black
                if let picture {
                    if full {
                        Image(uiImage: picture).resizable().aspectRatio(contentMode: .fill)
                            .frame(width: screen.size.width, height: screen.size.height)
                            .clipped()
                    } else {
                        // The same picture, blurred, fills the wall behind it.
                        Image(uiImage: picture).resizable().aspectRatio(contentMode: .fill)
                            .frame(width: screen.size.width, height: screen.size.height)
                            .clipped()
                            .blur(radius: 70)
                            .overlay(Color.black.opacity(0.55))
                            .clipped()
                        framed(picture, in: screen.size)
                    }
                } else {
                    Text(works.isEmpty ? "Hanging the first painting…" : "").font(.system(size: 34, weight: .semibold)).opacity(0.7)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                HStack(alignment: .bottom) {
                    if let work {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(work.title).font(.system(size: 34, weight: .bold)).lineLimit(2)
                            Text(work.artist + (work.date.isEmpty ? "" : ", \(work.date)")).font(.system(size: 27)).opacity(0.85)
                        }
                        .padding(.horizontal, 26)
                        .padding(.vertical, 16)
                        .background(.black.opacity(full ? 0.55 : 0), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    }
                    Spacer(minLength: 40)
                    Text(Format.time(date, hour24: layout.clock24 ?? false))
                        .font(.system(size: 66, weight: .bold, design: .rounded))
                        .padding(.horizontal, 26)
                        .padding(.vertical, 10)
                        .background(.black.opacity(full ? 0.55 : 0), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
                .padding(.horizontal, 70)
                .padding(.bottom, 46)
            }
        }
        .task(id: collection) {
            if let api = model.api { works = (try? await api.artworks(collection)) ?? [] }
        }
        .task(id: work?.image) {
            guard let address = work?.image, loaded[address] == nil, let url = URL(string: address) else { return }
            if let (data, _) = try? await URLSession.shared.data(from: url), let image = UIImage(data: data) {
                if loaded.count > 6 { loaded.removeAll() } // paintings are large; keep only a few
                loaded[address] = BorderTrim.trimmed(image)
            }
        }
    }

    /// The picture at the largest size the wall allows, by its own proportions, in its frame.
    private func framed(_ picture: UIImage, in screen: CGSize) -> some View {
        let room = CGSize(width: screen.width - 240 - frameWidth * 2, height: screen.height - 250 - frameWidth * 2)
        let ratio = picture.size.width / max(1, picture.size.height)
        let width = min(room.width, room.height * ratio)
        return Image(uiImage: picture)
            .resizable()
            .frame(width: width, height: width / ratio)
            .padding(frameWidth)
            .background(frameFill)
            .shadow(color: .black.opacity(0.6), radius: 40, y: 24)
            .position(x: screen.width / 2, y: (screen.height - 170) / 2 + 20)
    }

    private var frameWidth: CGFloat {
        switch options["frame"] {
        case "black", "white": return 16
        case "oak", "walnut": return 24
        case "gold": return 28
        default: return 0
        }
    }

    private var frameFill: some ShapeStyle {
        switch options["frame"] {
        case "black": return AnyShapeStyle(LinearGradient(colors: [Color(hex: 0x2B2B2E), Color(hex: 0x0C0C0D)], startPoint: .topLeading, endPoint: .bottomTrailing))
        case "white": return AnyShapeStyle(LinearGradient(colors: [.white, Color(hex: 0xE4E2DD)], startPoint: .topLeading, endPoint: .bottomTrailing))
        case "oak": return AnyShapeStyle(LinearGradient(colors: [Color(hex: 0xD9B17C), Color(hex: 0xB98A52)], startPoint: .topLeading, endPoint: .bottomTrailing))
        case "walnut": return AnyShapeStyle(LinearGradient(colors: [Color(hex: 0x6B4630), Color(hex: 0x40281A)], startPoint: .topLeading, endPoint: .bottomTrailing))
        case "gold": return AnyShapeStyle(LinearGradient(colors: [Color(hex: 0xF6E3A1), Color(hex: 0xB98A2E), Color(hex: 0xF3D98A), Color(hex: 0x8F6A1F)], startPoint: .topLeading, endPoint: .bottomTrailing))
        default: return AnyShapeStyle(Color.clear)
        }
    }
}

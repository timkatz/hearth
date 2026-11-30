import SwiftUI

/// The standby faces the TV can draw. The ids are the web app's, so the choice is shared.
enum StandbyFace: String, CaseIterable {
    case digital, numerals, complications, widgets, glance, art, landscape, weather, calendar, solar, duo, tall, flip, words, stacked, day, rings, world, neon, aurora, float, night

    var title: String {
        switch self {
        case .digital: return "Digital"
        case .numerals: return "Analog"
        case .art: return "Art"
        case .landscape: return "Landscape"
        case .weather: return "Weather"
        case .flip: return "Flip"
        case .words: return "Words"
        case .stacked: return "Stacked"
        case .day: return "Day"
        case .rings: return "Rings"
        case .world: return "World"
        case .neon: return "Neon"
        case .float: return "Float"
        case .night: return "Night"
        case .complications: return "Complications"
        case .widgets: return "Widgets"
        case .glance: return "Glance"
        case .calendar: return "Calendar"
        case .solar: return "Solar"
        case .duo: return "Duo"
        case .tall: return "Tall"
        case .aurora: return "Aurora"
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
    @State private var named: String?

    var body: some View {
        let face = StandbyFace.resolve(model.standbyOverride ?? layout.standby.active)
        TimelineView(.periodic(from: .now, by: 1)) { moment in
            FaceStage(face: face, date: moment.date, layout: layout, artStep: artStep + model.artStepOverride)
            .id(face)
            .transition(.opacity)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.black)
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.5), value: face)
            .overlay(alignment: .top) {
                // The face's name, for a moment after changing to it.
                if let named {
                    Text(named)
                        .font(.system(size: 30, weight: .semibold))
                        .padding(.horizontal, 30)
                        .padding(.vertical, 14)
                        .background(.black.opacity(0.55), in: Capsule())
                        .overlay(Capsule().strokeBorder(.white.opacity(0.25), lineWidth: 1))
                        .padding(.top, 50)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
        }
        // While standby shows, tvOS neither starts its own screen saver nor sleeps: the
        // screen stays a clock or a painting, like a picture-frame television.
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .task(id: named) {
            guard named != nil else { return }
            try? await Task.sleep(for: .seconds(1.8))
            withAnimation(.easeOut(duration: 0.4)) { named = nil }
        }
        .focusable()
        .focused($hasFocus)
        .focusEffectDisabled()
        .onAppear { hasFocus = true }
        .onTapGesture { model.touch() }
        .onLongPressGesture(minimumDuration: 0.5) { showingOptions = true }
        .onPlayPauseCommand { model.touch() }
        // Back leaves standby for the dashboard, rather than leaving Hearth for the home screen.
        .onExitCommand { model.touch() }
        .onMoveCommand { direction in
            switch direction {
            // On the Art face a sideways swipe turns to another painting, as leafing through
            // pictures does; up and down always change the face.
            case .left: if face == .art { artStep -= 1 } else { change(face, by: -1) }
            case .right: if face == .art { artStep += 1 } else { change(face, by: 1) }
            case .up: change(face, by: -1)
            case .down: change(face, by: 1)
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
        withAnimation(.easeOut(duration: 0.25)) { named = next.title }
        model.editStandby { $0["active"] = next.rawValue }
    }
}

/// One face, drawn for a moment in time: the whole of what standby shows.
struct FaceStage: View {
    let face: StandbyFace
    let date: Date
    let layout: BoardLayout
    var artStep = 0

    var body: some View {
        ZStack {
            let tint = Tint.named(layout.faces.first?.tint ?? "periwinkle")
            let hour24 = layout.clock24 ?? false
            switch face {
            case .digital: DigitalFace(date: date, layout: layout)
            case .numerals: AnalogFace(date: date, tint: tint)
            case .art: ArtFace(date: date, layout: layout, step: artStep)
            case .night: NightFace(date: date, hour24: hour24)
            case .landscape: LandscapeFace(date: date, hour24: hour24)
            case .weather: WeatherFace(date: date, layout: layout)
            case .flip: FlipFace(date: date, hour24: hour24)
            case .words: WordsFace(date: date, tint: tint)
            case .stacked: StackedFace(date: date, tint: tint, hour24: hour24)
            case .day: DayFace(date: date, hour24: hour24)
            case .rings: RingsFace(date: date, hour24: hour24)
            case .world: WorldFace(date: date, tint: tint, hour24: hour24)
            case .neon: NeonFace(date: date, tint: tint, hour24: hour24)
            case .float: FloatFace(date: date, tint: tint, hour24: hour24)
            case .complications: ComplicationsFace(date: date, layout: layout, tint: tint)
            case .widgets: WidgetsFace(date: date, layout: layout, tint: tint)
            case .glance: GlanceFace(date: date, layout: layout, tint: tint)
            case .calendar: CalendarFace(date: date, layout: layout, tint: tint)
            case .solar: SolarFace(date: date, layout: layout)
            case .duo: DuoFace(date: date, layout: layout, tint: tint)
            case .tall: TallFace(date: date, layout: layout, tint: tint)
            case .aurora: AuroraFace(date: date, tint: tint, hour24: hour24)
            }
        }
    }
}

/// A face drawn at screen size and scaled down, live: what choosing it will give.
struct FacePreview: View {
    let face: StandbyFace
    let layout: BoardLayout
    let width: CGFloat

    var body: some View {
        let scale = width / 1920
        TimelineView(.periodic(from: .now, by: 1)) { moment in
            FaceStage(face: face, date: moment.date, layout: layout)
                .frame(width: 1920, height: 1080)
                .background(Color.black)
                .clipped()
        }
        .scaleEffect(scale, anchor: .topLeading)
        .frame(width: width, height: 1080 * scale, alignment: .topLeading)
        .clipped()
    }
}

/// Shifts its content a little each minute so nothing burns into the panel.
struct Drift: ViewModifier {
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
    @State private var next: CalendarEvent?
    /// When this face, or a painting asked for by hand, appeared.
    @State private var arrived = Date()
    /// "With each new painting": the label and clock show for the first seconds of each
    /// painting's turn, then fade. Worked out from the clock, so nothing can leave them up.
    private var captionShown: Bool {
        let intoTurn = date.timeIntervalSince1970.truncatingRemainder(dividingBy: changeEvery)
        return intoTurn < 9 || date.timeIntervalSince(arrived) < 9
    }
    private var briefly: Bool { options["label"] == "briefly" }

    private var options: [String: String] { (layout.standby.faces["art"]?.options ?? [:]).merging(model.artOverride) { _, tried in tried } }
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
                        switch bezel ? "mat" : (options["wall"] ?? "picture") {
                        case "mat": matColor
                        case "dark": LinearGradient(colors: [Color(hex: 0x35322E), Color(hex: 0x1B1917)], startPoint: .top, endPoint: .bottom)
                        case "light": LinearGradient(colors: [Color(hex: 0xEDE8DF), Color(hex: 0xD8D2C6)], startPoint: .top, endPoint: .bottom)
                        case "color": LinearGradient(colors: [tint.light, tint.deep], startPoint: .top, endPoint: .bottom)
                        case "black": Color.black
                        default:
                            // The same picture, blurred, fills the wall behind it.
                            Image(uiImage: picture).resizable().aspectRatio(contentMode: .fill)
                                .frame(width: screen.size.width, height: screen.size.height)
                                .clipped()
                                .blur(radius: 70)
                                .overlay(Color.black.opacity(0.55))
                                .clipped()
                        }
                        framed(picture, in: screen.size)
                    }
                } else {
                    Text(works.isEmpty ? "Hanging the first painting…" : "").font(.system(size: 34, weight: .semibold)).opacity(0.7)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                HStack(alignment: .bottom) {
                    if let work, options["label"] != "hidden" {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(work.title).font(labelFont(34, .bold)).fixedSize(horizontal: false, vertical: true) // a title is never cut short
                            Text(work.artist + (work.date.isEmpty ? "" : ", \(work.date)")).font(labelFont(27, .regular)).opacity(0.85)
                        }
                        .modifier(LabelPlate(style: options["labelstyle"] ?? "glass", floating: full || briefly, scale: labelScale))
                    }
                    Spacer(minLength: 40)
                    if corner != "nothing" {
                        cornerView
                            .modifier(LabelPlate(style: options["labelstyle"] ?? "glass", floating: full || briefly, scale: cornerScale))
                    }
                }
                .foregroundStyle(lightWall && !full && !briefly ? Color(hex: 0x1D1B18) : .white)
                // Framed to the screen: shown briefly they lie wholly inside the picture; shown
                // always they sit on the mat beneath it, clear of the painting.
                .padding(.horizontal, bezel ? (briefly ? (picture.map { bezelWindow($0, in: screen.size).minX } ?? bezelEdge) + 34 : bezelEdge + 6) : 70)
                .padding(.bottom, bezel ? (briefly ? (picture.map { screen.size.height - bezelWindow($0, in: screen.size).maxY } ?? bezelEdge) + 34 : rim + max(10, (bezelBand - rim - 96) / 2)) : 46)
                .opacity(briefly && !captionShown ? 0 : 1)
                .animation(.easeInOut(duration: 1.4), value: captionShown)
            }
        }
        .onAppear { arrived = Date() }
        .task(id: corner) {
            guard corner == "next-event", let api = model.api, let calendar = layout.context.calendar else { return }
            next = (try? await api.events(calendar))?.first
        }
        .onChange(of: step) { arrived = Date() }
        .task(id: collection + (options["shapes"] ?? "") + (options["order"] ?? "")) {
            if let api = model.api {
                let all = (try? await api.artworks(collection)) ?? []
                // "Wide ones only": leave out paintings much narrower than the screen
                let wide = all.filter { ($0.ratio ?? 2) >= 1.3 }
                var chosen = options["shapes"] == "wide" && !wide.isEmpty ? wide : all
                // Shuffled: a fresh order each day, the same on every screen. The rule is the
                // web app's, so a television and a tablet side by side show the same painting.
                if options["order"] == "shuffled" {
                    let day = Int(Date().timeIntervalSince1970 / 86_400)
                    func mixed(_ text: String) -> UInt32 {
                        var h: UInt32 = 2166136261
                        for unit in text.utf16 { h = (h ^ UInt32(unit)) &* 16777619 }
                        return h
                    }
                    chosen.sort { mixed($0.image + String(day)) < mixed($1.image + String(day)) }
                }
                works = chosen
            }
        }
        .task(id: work?.image) {
            guard let address = work?.image, loaded[address] == nil else { return }
            // From Hearth, which keeps each painting at a size a television can use; the
            // demo has no server, so there it comes from the museum.
            guard let url = model.api.flatMap({ $0.demo == nil ? $0.url("api/art/image", ["u": address]) : nil }) ?? URL(string: address) else { return }
            if let (data, _) = try? await URLSession.shared.data(from: url), let image = BorderTrim.sized(data) {
                if loaded.count > 6 { loaded.removeAll() } // paintings are large; keep only a few
                if BorderTrim.hasGreyCard(image) {
                    works.removeAll { $0.image == address } // a studio photograph: pass over it
                } else {
                    loaded[address] = BorderTrim.trimmed(image)
                }
            }
        }
    }

    /// The picture at the largest size the wall allows, by its own proportions, in its frame.
    @ViewBuilder
    private func framed(_ picture: UIImage, in screen: CGSize) -> some View {
        if bezel {
            // The mat is the wall, the same width all round; the painting fills the window
            // cut in it, cropped to the window's shape.
            let place = bezelWindow(picture, in: screen)
            let window = place.size
            Image(uiImage: picture)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: window.width, height: window.height)
                .clipped()
                // The picture lies behind the mat: the mat's shadow falls onto it from above...
                .overlay(Rectangle().stroke(.black.opacity(0.55), lineWidth: 10).blur(radius: 7).offset(x: 3, y: 6).clipped())
                .overlay(Rectangle().strokeBorder(.black.opacity(0.3), lineWidth: 1))
                // ...and the slanted cut of its window shows the board's pale core: shaded
                // above, lit below.
                .padding(6)
                .background(LinearGradient(colors: [Color(hex: 0xDEDBD3), Color(hex: 0xF4F2EC), .white], startPoint: .top, endPoint: .bottom), ignoresSafeAreaEdges: [])
                .overlay(Rectangle().strokeBorder(.black.opacity(0.14), lineWidth: 1))
                .position(x: place.midX, y: place.midY)
            if rim > 0 {
                // black is flat, so it runs into the television's own black surround
                Rectangle().strokeBorder(options["frame"] == "black" ? AnyShapeStyle(Color.black) : AnyShapeStyle(frameFill), lineWidth: rim)
                    .overlay(Rectangle().strokeBorder(.black.opacity(0.35), lineWidth: 3).padding(rim).blur(radius: 3))
                    .frame(width: screen.width, height: screen.height)
                    .position(x: screen.width / 2, y: screen.height / 2)
            }
        } else {
            hung(picture, in: screen)
        }
    }

    private func hung(_ picture: UIImage, in screen: CGSize) -> some View {
        let bare = briefly || (options["label"] == "hidden" && options["corner"] == "nothing") // nothing under the picture
        let below: CGFloat = bare ? 0 : 170
        let room = CGSize(width: screen.width - 240 - (frameWidth + matWidth) * 2, height: screen.height - 80 - below - (frameWidth + matWidth) * 2)
        let ratio = picture.size.width / max(1, picture.size.height)
        // Medium and Small hang the same picture smaller on the wall.
        let hangs: CGFloat = options["size"] == "medium" ? 0.78 : options["size"] == "small" ? 0.56 : 1
        let width = min(room.width, room.height * ratio) * hangs
        return Image(uiImage: picture)
            .resizable()
            .frame(width: width, height: width / ratio)
            // behind a mat the picture is set back: the mat's shadow falls onto it from above
            .overlay(Rectangle().stroke(.black.opacity(matWidth > 0 ? 0.5 : 0), lineWidth: 8).blur(radius: 6).offset(x: 2, y: 5).clipped())
            .overlay(Rectangle().strokeBorder(.black.opacity(matWidth > 0 ? 0.25 : 0), lineWidth: 1)) // the mat's cut edge
            .padding(matWidth)
            .background(matColor, ignoresSafeAreaEdges: [])
            .padding(frameWidth)
            .background(frameFill, ignoresSafeAreaEdges: [])
            .compositingGroup() // one object casting one shadow, not each layer its own
            .shadow(color: .black.opacity(!bezel && (frameWidth > 0 || options["wall"] != "mat") ? (lightWall ? 0.3 : 0.6) : 0), radius: 40, y: 24)
            .position(x: screen.width / 2, y: (screen.height - below) / 2 + (bare ? 0 : 20))
    }

    private var tint: Tint { Tint.named(layout.faces.first?.tint ?? "periwinkle") }
    /// The screen's own edge as the frame: the mat runs out to it.
    private var bezel: Bool { options["size"] == "full-framed" || options["frame"] == "bezel" }
    /// How wide the frame is when it runs round the edge of the screen.
    private var rim: CGFloat { frameWidth * 1.6 }
    /// Framed to the screen: how far the picture's window is from the screen's edge.
    private var bezelEdge: CGFloat {
        let chosen = options["mat"] ?? "none"
        let mat: CGFloat = chosen == "thin" ? 26 : chosen == "narrow" ? 54 : chosen == "wide" ? 162 : chosen == "medium" || rim == 0 ? 97 : 0
        return mat + rim
    }
    /// Where the picture's window lies on the screen when framed to it: the whole painting
    /// in a window of its own shape, or the room filled and the painting cropped.
    private func bezelWindow(_ picture: UIImage, in screen: CGSize) -> CGRect {
        let edge = bezelEdge
        var room = CGRect(x: edge + 6, y: edge + 6, width: screen.width - edge * 2 - 12, height: screen.height - edge - bezelBand - 12)
        let ratio = picture.size.width / max(1, picture.size.height)
        guard options["fit"] != "crop" else { return room }
        // "Trimmed a little" lets the window be up to 1.3 times wider (or taller) than the
        // painting, losing a little of it to bring the mat nearer to even.
        let grow: CGFloat = options["fit"] == "whole" ? 1 : 1.3
        // A painting narrower than the screen leaves deep mat at its sides; a sliver above
        // and below then looks cut short, so the top and bottom grow with the sides.
        let lift = min(70, max(0, (room.width - room.height * ratio * grow) / 6))
        room = room.insetBy(dx: 0, dy: lift)
        let size = CGSize(width: min(room.width, room.height * ratio * grow), height: min(room.height, room.width * grow / ratio))
        return CGRect(x: room.midX - size.width / 2, y: room.midY - size.height / 2, width: size.width, height: size.height)
    }

    /// ...and from its bottom edge, which is deeper when a label is always shown beneath.
    private var bezelBand: CGFloat {
        let bare = briefly || (options["label"] == "hidden" && options["corner"] == "nothing")
        return bare ? bezelEdge : max(bezelEdge, rim + 150)
    }

    private var matWidth: CGFloat {
        switch options["mat"] ?? "none" {
        case "none" where bezel: return 56
        case "thin": return 14
        case "narrow": return 28
        case "medium": return 56
        case "wide": return 100
        default: return 0
        }
    }
    private var matColor: Color {
        switch options["matcolor"] {
        case "cream": return Color(hex: 0xEFE6D2)
        case "stone": return Color(hex: 0xB9B4AA)
        case "charcoal": return Color(hex: 0x3A3A3D)
        case "black": return Color(hex: 0x111113)
        default: return Color(hex: 0xF8F7F3)
        }
    }
    /// Whether the wall is pale, so what is written on it must be dark.
    private var lightWall: Bool {
        switch bezel ? "mat" : options["wall"] {
        case "light": return true
        case "mat": return !["charcoal", "black"].contains(options["matcolor"] ?? "white")
        default: return false
        }
    }

    /// What the corner shows: as the web app has it. An older setting only hid the clock.
    private var corner: String { options["corner"] ?? (options["clock"] == "hidden" ? "nothing" : "clock") }

    /// The corner: a line the height of the label's title, and under it one the height of
    /// the painter's name, so the two plates match at the same size.
    private var cornerView: some View {
        let design: Font.Design = options["labelstyle"] == "card" ? .serif : .rounded
        let weather = model.home.live(layout.context.weather)
        let big = Font.system(size: 46 * cornerScale, weight: .bold, design: design)
        let small = Font.system(size: 27 * cornerScale, weight: .regular, design: options["labelstyle"] == "card" ? .serif : .default)
        let time = Format.time(date, hour24: layout.clock24 ?? false)
        let outside = weather.map { "\(Format.degrees($0.attributes["temperature"])) \(Format.condition($0.state))" } ?? "Weather not set up"
        return VStack(alignment: .trailing, spacing: 2) {
            switch corner {
            case "clock-and-date":
                Text(time).font(big).monospacedDigit()
                Text(date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())).font(small).opacity(0.85)
            case "clock-and-weather":
                Text(time).font(big).monospacedDigit()
                Text(outside).font(small).opacity(0.85)
            case "weather":
                Text(weather.map { Format.degrees($0.attributes["temperature"]) } ?? "–").font(big)
                Text(weather.map { Format.condition($0.state) } ?? "Weather not set up").font(small).opacity(0.85)
            case "next-event":
                Text(next?.title ?? "Nothing coming up").font(.system(size: 34 * cornerScale, weight: .bold, design: design == .serif ? .serif : .default)).lineLimit(1)
                if let next { Text(Format.when(next)).font(small).opacity(0.85) }
            default:
                Text(time).font(big).monospacedDigit()
            }
        }
    }

    private var labelScale: CGFloat { scale(options["labelsize"]) }
    private var cornerScale: CGFloat { scale(options["cornersize"]) }
    private func scale(_ size: String?) -> CGFloat {
        switch size {
        case "extra-small": return 0.5
        case "small": return 0.7
        case "large": return 1.35
        case "extra-large": return 1.75
        default: return 1
        }
    }
    private func labelFont(_ size: CGFloat, _ weight: Font.Weight) -> Font {
        .system(size: size * labelScale, weight: weight, design: options["labelstyle"] == "card" ? .serif : .default)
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

// MARK: - More faces, following the web app's

/// The sky through the day, with the sun and then the moon crossing it over hills.
private struct LandscapeFace: View {
    let date: Date
    let hour24: Bool

    var body: some View {
        let calendar = Calendar.current
        let hour = Double(calendar.component(.hour, from: date)) + Double(calendar.component(.minute, from: date)) / 60
        let phase = hour < 5.5 || hour >= 20.5 ? 0 : hour < 8 ? 1 : hour < 17 ? 2 : 3
        let sky: [(UInt32, UInt32)] = [(0x070B22, 0x1C2A5E), (0x6F7FD0, 0xF6B07A), (0x3F93E6, 0xBFE3FF), (0x4B3F9E, 0xFF8F5E)]
        let hills: [[UInt32]] = [[0x1D2A55, 0x141D40, 0x0C1330], [0x8D74B8, 0x5D4A94, 0x3C2F6C], [0x6FBF86, 0x439568, 0x2C7350], [0x8A5FA6, 0x5A3F86, 0x382A62]]
        let sunUp = hour >= 6 && hour < 18
        let along = sunUp ? (hour - 6) / 12 : (hour + 6).truncatingRemainder(dividingBy: 24) / 12
        GeometryReader { geometry in
            let size = geometry.size
            ZStack(alignment: .topLeading) {
                LinearGradient(colors: [Color(hex: sky[phase].0), Color(hex: sky[phase].1)], startPoint: .top, endPoint: .bottom)
                // kept to the right of the clock, so white type never sits on a white moon
                Circle()
                    .fill(sunUp ? Color(hex: 0xFFE066) : Color(hex: 0xF1F4FF))
                    .frame(width: 150, height: 150)
                    .shadow(color: (sunUp ? Color(hex: 0xFFF3B0) : Color(hex: 0xDFE6FF)).opacity(0.5), radius: 60)
                    .position(x: size.width * (0.58 + along * 0.32), y: size.height * (0.56 - sin(.pi * along) * 0.42))
                Canvas { context, canvas in
                    let shapes: [[(Double, Double)]] = [
                        [(0, 0.70), (0.19, 0.55), (0.31, 0.60), (0.5, 0.68), (0.81, 0.50), (1, 0.62)],
                        [(0, 0.80), (0.25, 0.66), (0.44, 0.82), (0.62, 0.74), (0.87, 0.70), (1, 0.78)],
                        [(0, 0.90), (0.19, 0.82), (0.37, 0.92), (0.56, 0.86), (0.87, 0.88), (1, 0.84)],
                    ]
                    for (index, points) in shapes.enumerated() {
                        var path = Path()
                        path.move(to: CGPoint(x: 0, y: canvas.height))
                        path.addLine(to: CGPoint(x: 0, y: canvas.height * points[0].1))
                        for i in 1..<points.count {
                            let previous = points[i - 1], next = points[i]
                            let middle = (previous.0 + next.0) / 2
                            path.addCurve(to: CGPoint(x: canvas.width * next.0, y: canvas.height * next.1),
                                          control1: CGPoint(x: canvas.width * middle, y: canvas.height * previous.1),
                                          control2: CGPoint(x: canvas.width * middle, y: canvas.height * next.1))
                        }
                        path.addLine(to: CGPoint(x: canvas.width, y: canvas.height))
                        path.closeSubpath()
                        context.fill(path, with: .color(Color(hex: hills[phase][index])))
                    }
                }
                VStack(alignment: .leading, spacing: 0) {
                    Text(Format.time(date, hour24: hour24)).font(.system(size: 250, weight: .bold, design: .rounded)).monospacedDigit()
                    Text(Format.longDate(date)).font(.system(size: 44, weight: .semibold)).padding(.leading, 10)
                }
                .shadow(color: .black.opacity(0.25), radius: 18, y: 4)
                .padding(.leading, 90)
                .padding(.top, 60)
            }
        }
    }
}

/// The sky as the background: its color follows the conditions and the time of day.
private struct WeatherFace: View {
    @Environment(AppModel.self) private var model
    let date: Date
    let layout: BoardLayout

    var body: some View {
        let weather = model.home.live(layout.context.weather)
        let state = weather?.state ?? ""
        let night = state.contains("night") || model.home.entity(layout.context.sun)?.state == "below_horizon"
        let colors: [UInt32] = state.contains("lightning") ? [0x1C2230, 0x4A5568]
            : state.contains("snow") ? [0x8FA3B8, 0xDFE7EE]
            : state.contains("rain") || state.contains("pour") ? [0x3D4C5E, 0x74869A]
            : state.contains("fog") ? [0x8A949C, 0xC9CFD3]
            : night ? [0x0B1437, 0x2B3F7A]
            : state.contains("cloud") ? [0x6F879C, 0xB5C3CF] : [0x2F7FD6, 0x8CC4F2]
        ZStack {
            LinearGradient(colors: colors.map { Color(hex: $0) }, startPoint: .top, endPoint: .bottom)
            if state.contains("rain") || state.contains("pour") || state.contains("lightning") {
                // rain, falling at a slant, placed by a fixed pattern so it doesn't jump each second
                Canvas { context, size in
                    let beat = date.timeIntervalSince1970
                    for i in 0..<70 {
                        let x = Double((i * 37) % 100) / 100 * size.width
                        let speed = 0.6 + Double((i * 29) % 40) / 100
                        let fall = (beat * speed + Double((i * 53) % 100) / 100).truncatingRemainder(dividingBy: 1)
                        let y = fall * (size.height + 200) - 100
                        var drop = Path()
                        drop.move(to: CGPoint(x: x, y: y))
                        drop.addLine(to: CGPoint(x: x - 18, y: y + 90))
                        context.stroke(drop, with: .color(.white.opacity(0.4)), lineWidth: 2.5)
                    }
                }
            }
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text(weather?.name ?? "Weather")
                    Spacer()
                    Text(Format.time(date, hour24: layout.clock24 ?? false)).font(.system(size: 60, weight: .bold, design: .rounded))
                }
                .font(.system(size: 44, weight: .semibold))
                Spacer()
                HStack(alignment: .center, spacing: 40) {
                    Text(Format.degrees(weather?.attributes["temperature"]))
                        .font(.system(size: 400, weight: .semibold, design: .rounded))
                    Image(systemName: Format.weatherSymbol(state)).symbolRenderingMode(.multicolor).font(.system(size: 200))
                }
                Spacer()
                HStack(spacing: 70) {
                    Text(weather == nil ? "Choose a place in Settings on the web" : Format.condition(state)).fontWeight(.bold)
                    if let humidity = weather?.attributes["humidity"]?.double { Text("\(Int(humidity))% humidity") }
                    if let wind = weather?.attributes["wind_speed"]?.double { Text("\(Int(wind)) \(weather?.attributes["wind_speed_unit"]?.string ?? "") wind") }
                }
                .font(.system(size: 44, weight: .medium))
            }
            .padding(.horizontal, 100)
            .padding(.vertical, 70)
            .shadow(color: .black.opacity(0.2), radius: 16, y: 3)
        }
    }
}

/// Two dark cards with the hour and the minute, split across the middle.
private struct FlipFace: View {
    let date: Date
    let hour24: Bool

    var body: some View {
        let parts = Format.time(date, hour24: hour24).split(separator: ":").map(String.init)
        ZStack {
            Color(hex: 0x0B0B0D)
            VStack(spacing: 50) {
                HStack(spacing: 44) {
                    ForEach(Array(parts.enumerated()), id: \.offset) { _, part in
                        Text(part)
                            .font(.system(size: 400, weight: .heavy, design: .rounded))
                            .monospacedDigit()
                            .frame(width: 640, height: 520)
                            .background(LinearGradient(colors: [Color(hex: 0x26262A), Color(hex: 0x17171A)], startPoint: .top, endPoint: .bottom), in: RoundedRectangle(cornerRadius: 50, style: .continuous))
                            .overlay(Rectangle().fill(.black.opacity(0.75)).frame(height: 6))
                    }
                }
                Text(Format.longDate(date)).font(.system(size: 46, weight: .semibold)).foregroundStyle(.white.opacity(0.75))
            }
            .modifier(Drift(date: date))
        }
    }
}

/// The time as a sentence, rounded to the nearest five minutes.
private struct WordsFace: View {
    let date: Date
    let tint: Tint

    private static let hours = ["twelve", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven"]
    private static let past = ["", "five past", "ten past", "quarter past", "twenty past", "twenty-five past", "half past"]
    private static let to = ["", "five to", "ten to", "quarter to", "twenty to", "twenty-five to"]

    static func words(hours hour24: Int, minutes: Int) -> [String] {
        var step = Int((Double(minutes) / 5).rounded())
        var hour = hour24
        if step == 12 {
            step = 0
            hour += 1
        }
        if step == 0 { return ["It's \(hours[hour % 12])", "o'clock"] }
        if step <= 6 { return ["It's \(past[step])", hours[hour % 12]] }
        return ["It's \(to[12 - step])", hours[(hour + 1) % 12]]
    }

    var body: some View {
        let calendar = Calendar.current
        let lines = Self.words(hours: calendar.component(.hour, from: date), minutes: calendar.component(.minute, from: date))
        ZStack(alignment: .leading) {
            LinearGradient(colors: [tint.light, tint.deep], startPoint: .topLeading, endPoint: .bottomTrailing)
            VStack(alignment: .leading, spacing: 0) {
                Text(lines[0]).foregroundStyle(.white.opacity(0.6))
                Text(lines[1])
            }
            .font(.system(size: 190, weight: .heavy, design: .rounded))
            .minimumScaleFactor(0.5)
            .lineLimit(1)
            .padding(.horizontal, 110)
            .modifier(Drift(date: date))
        }
    }
}

/// The hour over the minute, as large as the screen allows.
private struct StackedFace: View {
    let date: Date
    let tint: Tint
    let hour24: Bool

    var body: some View {
        let parts = Format.time(date, hour24: hour24).split(separator: ":").map(String.init)
        ZStack {
            LinearGradient(colors: [tint.light, tint.deep], startPoint: .top, endPoint: .bottom)
            VStack(spacing: -70) {
                Text(parts.first.map { $0.count == 1 ? "0" + $0 : $0 } ?? "")
                Text(parts.last ?? "").foregroundStyle(.white.opacity(0.55))
            }
            .font(.system(size: 400, weight: .heavy, design: .rounded))
            .monospacedDigit()
            .modifier(Drift(date: date))
        }
    }
}

/// The day of the month, with the weekday above and the time below.
private struct DayFace: View {
    let date: Date
    let hour24: Bool

    var body: some View {
        ZStack {
            Color(hex: 0x1C1C1E)
            VStack(spacing: -20) {
                Text(date.formatted(.dateTime.weekday(.wide)).uppercased())
                    .font(.system(size: 90, weight: .heavy))
                    .tracking(8)
                    .foregroundStyle(Color(hex: 0xFF9F0A))
                Text(date.formatted(.dateTime.day()))
                    .font(.system(size: 560, weight: .heavy, design: .rounded))
                Text(Format.time(date, hour24: hour24))
                    .font(.system(size: 76, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.85))
            }
            .modifier(Drift(date: date))
        }
    }
}

/// Three rings filling clockwise from the top as the hour, minute and second pass.
private struct RingsFace: View {
    let date: Date
    let hour24: Bool

    var body: some View {
        let calendar = Calendar.current
        let second = Double(calendar.component(.second, from: date))
        let minute = Double(calendar.component(.minute, from: date)) + second / 60
        let hour = Double(calendar.component(.hour, from: date) % 12) + minute / 60
        let rings: [(String, UInt32, Double, CGFloat)] = [("Hours", 0xFA114F, hour / 12, 900), ("Minutes", 0x92E82A, minute / 60, 730), ("Seconds", 0x1EEAEF, second / 60, 560)]
        ZStack {
            Color.black
            VStack(spacing: 30) {
                ZStack {
                    ForEach(rings, id: \.0) { ring in
                        Circle().stroke(Color(hex: ring.1).opacity(0.22), lineWidth: 70).frame(width: ring.3, height: ring.3)
                        Circle().trim(from: 0, to: max(0.002, ring.2))
                            .stroke(Color(hex: ring.1), style: StrokeStyle(lineWidth: 70, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .frame(width: ring.3, height: ring.3)
                    }
                    VStack(spacing: 0) {
                        Text(Format.time(date, hour24: hour24)).font(.system(size: 120, weight: .bold, design: .rounded)).monospacedDigit()
                        Text(date.formatted(.dateTime.weekday(.abbreviated).day()).uppercased()).font(.system(size: 34, weight: .semibold)).foregroundStyle(.white.opacity(0.7))
                    }
                }
                .scaleEffect(0.92)
                .frame(height: 900)
                HStack(spacing: 50) {
                    ForEach(rings, id: \.0) { ring in
                        Label { Text(ring.0) } icon: { Circle().fill(Color(hex: ring.1)).frame(width: 22, height: 22) }
                    }
                }
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(.white.opacity(0.75))
            }
        }
    }
}

/// Four places at once, each on its own pane of glass. Home is the lit one.
private struct WorldFace: View {
    let date: Date
    let tint: Tint
    let hour24: Bool

    private let places: [(String, String?)] = [("Home", nil), ("New York", "America/New_York"), ("London", "Europe/London"), ("Tokyo", "Asia/Tokyo")]

    var body: some View {
        ZStack {
            Wallpaper(tint: tint, pattern: "waves")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 40), GridItem(.flexible(), spacing: 40)], spacing: 40) {
                ForEach(places, id: \.0) { place in
                    let zone = place.1.flatMap(TimeZone.init(identifier:)) ?? .current
                    VStack(spacing: 4) {
                        Text(place.0).font(.system(size: 44, weight: .bold))
                        Text(time(in: zone)).font(.system(size: 200, weight: .semibold, design: .rounded)).monospacedDigit()
                        Text(day(in: zone)).font(.system(size: 36, weight: .semibold)).opacity(0.75)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 440)
                    .foregroundStyle(place.1 == nil ? tint.ink : .white)
                    .background(place.1 == nil ? AnyShapeStyle(.white.opacity(0.94)) : AnyShapeStyle(.white.opacity(0.14)), in: RoundedRectangle(cornerRadius: 50, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 50, style: .continuous).strokeBorder(.white.opacity(0.4), lineWidth: 1.5))
                }
            }
            .padding(70)
        }
    }

    private func time(in zone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = zone
        formatter.dateFormat = hour24 ? "HH:mm" : "h:mm"
        return formatter.string(from: date)
    }

    private func day(in zone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = zone
        formatter.dateFormat = "EEEE"
        return formatter.string(from: date)
    }
}

/// Thin figures that glow, in the home's color.
private struct NeonFace: View {
    let date: Date
    let tint: Tint
    let hour24: Bool

    var body: some View {
        ZStack {
            RadialGradient(colors: [tint.deep.opacity(0.45), .black], center: .center, startRadius: 0, endRadius: 1100)
            VStack(spacing: 10) {
                Text(Format.time(date, hour24: hour24))
                    .font(.system(size: 400, weight: .ultraLight, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .shadow(color: tint.light, radius: 30)
                    .shadow(color: tint.light.opacity(0.8), radius: 70)
                Text(Format.longDate(date)).font(.system(size: 44, weight: .medium)).foregroundStyle(tint.light)
            }
            .modifier(Drift(date: date))
        }
    }
}

/// The time resting in one corner of a dark screen, with a slow glow behind it.
private struct FloatFace: View {
    let date: Date
    let tint: Tint
    let hour24: Bool

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.black
            RadialGradient(colors: [tint.light.opacity(0.5), .clear], center: UnitPoint(x: 0.78, y: 0.25), startRadius: 0, endRadius: 900)
            VStack(alignment: .leading, spacing: 0) {
                Text(Format.time(date, hour24: hour24))
                    .font(.system(size: 240, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(LinearGradient(colors: [.white, tint.light], startPoint: .top, endPoint: .bottom))
                Text(Format.longDate(date)).font(.system(size: 44, weight: .semibold)).foregroundStyle(.white.opacity(0.85))
            }
            .padding(.leading, 110)
            .padding(.top, 90)
            .modifier(Drift(date: date))
        }
    }
}

/// What a label lies on when it floats over a painting: dark or light glass, a museum's
/// card, or nothing but its own shadow.
private struct LabelPlate: ViewModifier {
    let style: String
    let floating: Bool
    let scale: CGFloat

    func body(content: Content) -> some View {
        let padded = content.padding(.horizontal, 26 * scale).padding(.vertical, 14 * scale)
        if !floating {
            padded
        } else {
            switch style {
            case "light":
                padded.foregroundStyle(Color(hex: 0x1D1B18))
                    .background(Color(hex: 0xFAF9F5).opacity(0.86), in: RoundedRectangle(cornerRadius: 22 * scale, style: .continuous))
            case "card":
                padded.foregroundStyle(Color(hex: 0x2A2622))
                    .background(Color(hex: 0xF4EFE4), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                    .shadow(color: .black.opacity(0.4), radius: 14, y: 8)
            case "plain":
                content.foregroundStyle(.white).shadow(color: .black.opacity(0.85), radius: 6, y: 2).shadow(color: .black.opacity(0.6), radius: 24)
            default:
                padded.foregroundStyle(.white)
                    .background(.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 22 * scale, style: .continuous))
            }
        }
    }
}

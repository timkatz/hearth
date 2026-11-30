import SwiftUI

// The standby faces that show the home as well as the time: weather, what is next on the
// calendar, the sun's power. They follow the web app's faces of the same names.

/// What these faces show beyond the clock, fetched once and then every five minutes.
struct Facts {
    var events: [CalendarEvent] = []
    var energy: EnergyDay?
}

private struct WithFacts<Content: View>: View {
    @Environment(AppModel.self) private var model
    let layout: BoardLayout
    @ViewBuilder let content: (Facts) -> Content
    @State private var facts = Facts()

    var body: some View {
        content(facts)
            .task {
                while !Task.isCancelled {
                    if let api = model.api {
                        if let calendar = layout.context.calendar, let events = try? await api.events(calendar) { facts.events = events }
                        facts.energy = try? await api.energy()
                    }
                    try? await Task.sleep(for: .seconds(300))
                }
            }
    }
}

/// A pane of glass holding one fact.
private struct Pane<Content: View>: View {
    var lit = false
    var ink: Color = .white
    @ViewBuilder let content: Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 44, style: .continuous)
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(36)
            .foregroundStyle(lit ? ink : .white)
            .background(lit ? AnyShapeStyle(.white.opacity(0.95)) : AnyShapeStyle(.white.opacity(0.13)), in: shape)
            .overlay(shape.strokeBorder(.white.opacity(0.35), lineWidth: 1.5))
    }
}

private struct WeatherFact: View {
    @Environment(AppModel.self) private var model
    let layout: BoardLayout
    var size: CGFloat = 110

    var body: some View {
        let weather = model.home.live(layout.context.weather)
        VStack(alignment: .leading, spacing: 6) {
            Label(weather?.name ?? "Weather", systemImage: "cloud.sun.fill").font(.system(size: 28, weight: .semibold)).opacity(0.75)
            Spacer(minLength: 0)
            HStack(spacing: 18) {
                Text(Format.degrees(weather?.attributes["temperature"])).font(.system(size: size, weight: .semibold, design: .rounded))
                Image(systemName: Format.weatherSymbol(weather?.state ?? "")).symbolRenderingMode(.multicolor).font(.system(size: size * 0.6))
            }
            Text(weather == nil ? "No place chosen" : Format.condition(weather?.state ?? "")).font(.system(size: 32, weight: .medium)).opacity(0.85)
        }
    }
}

private struct EventsFact: View {
    let events: [CalendarEvent]
    var limit = 3

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Upcoming", systemImage: "calendar").font(.system(size: 28, weight: .semibold)).opacity(0.75)
            if events.isEmpty {
                Text("Nothing coming up").font(.system(size: 32, weight: .medium)).opacity(0.7)
            }
            ForEach(Array(events.prefix(limit).enumerated()), id: \.offset) { _, event in
                VStack(alignment: .leading, spacing: 2) {
                    Text(event.title).font(.system(size: 34, weight: .bold)).lineLimit(1)
                    Text(Format.when(event)).font(.system(size: 26, weight: .medium)).opacity(0.7)
                }
            }
            Spacer(minLength: 0)
        }
    }
}

private struct EnergyFact: View {
    @Environment(AppModel.self) private var model
    let layout: BoardLayout
    let energy: EnergyDay?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Solar", systemImage: "sun.max.fill").font(.system(size: 28, weight: .semibold)).opacity(0.75)
            Spacer(minLength: 0)
            Text(SolarFace.power(model.home.live(layout.context.solarPower))).font(.system(size: 84, weight: .semibold, design: .rounded))
            Text(energy.map { "\(Format.number($0.solar)) kWh made today" } ?? "Today's total isn't known yet").font(.system(size: 30, weight: .medium)).opacity(0.85)
        }
    }
}

/// A watch dial with hour marks and three hands.
private struct Dial: View {
    let date: Date
    var hand: Color = .white

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius = min(size.width, size.height) / 2
            func point(_ turn: Double, _ reach: Double) -> CGPoint {
                CGPoint(x: center.x + sin(turn * 2 * .pi) * radius * reach, y: center.y - cos(turn * 2 * .pi) * radius * reach)
            }
            func line(_ turn: Double, from: Double, to: Double, width: CGFloat, color: Color) {
                var path = Path()
                path.move(to: point(turn, from))
                path.addLine(to: point(turn, to))
                context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
            }
            for mark in 0..<60 {
                let hour = mark % 5 == 0
                line(Double(mark) / 60, from: hour ? 0.86 : 0.93, to: 0.97, width: hour ? radius * 0.022 : radius * 0.008, color: hand.opacity(hour ? 0.95 : 0.4))
            }
            let calendar = Calendar.current
            let second = Double(calendar.component(.second, from: date))
            let minute = Double(calendar.component(.minute, from: date)) + second / 60
            let hour = Double(calendar.component(.hour, from: date) % 12) + minute / 60
            line(hour / 12, from: -0.08, to: 0.5, width: radius * 0.055, color: hand)
            line(minute / 60, from: -0.08, to: 0.8, width: radius * 0.038, color: hand)
            line(second / 60, from: -0.14, to: 0.86, width: radius * 0.012, color: Color(hex: 0xFF9F0A))
            context.fill(Path(ellipseIn: CGRect(x: center.x - radius * 0.035, y: center.y - radius * 0.035, width: radius * 0.07, height: radius * 0.07)), with: .color(Color(hex: 0xFF9F0A)))
        }
    }
}

/// A dial with a fact in each corner, as a watch carries its complications.
struct ComplicationsFace: View {
    @Environment(AppModel.self) private var model
    let date: Date
    let layout: BoardLayout
    let tint: Tint

    var body: some View {
        WithFacts(layout: layout) { facts in
            ZStack {
                RadialGradient(colors: [Color(hex: 0x1B1E2B), .black], center: .center, startRadius: 0, endRadius: 1200)
                Dial(date: date).frame(width: 860, height: 860)
                VStack {
                    HStack(alignment: .top) {
                        corner(icon: Format.weatherSymbol(model.home.live(layout.context.weather)?.state ?? ""), big: Format.degrees(model.home.live(layout.context.weather)?.attributes["temperature"]), small: Format.condition(model.home.live(layout.context.weather)?.state ?? ""), multicolor: true)
                        Spacer()
                        corner(icon: "calendar", big: date.formatted(.dateTime.day()), small: date.formatted(.dateTime.weekday(.wide)), trailing: true)
                    }
                    Spacer()
                    HStack(alignment: .bottom) {
                        corner(icon: "sun.max.fill", big: SolarFace.power(model.home.live(layout.context.solarPower)), small: "Solar now")
                        Spacer()
                        corner(icon: "clock", big: facts.events.first?.title ?? "Nothing next", small: facts.events.first.map(Format.when) ?? "", trailing: true, text: true)
                    }
                }
                .padding(.horizontal, 110)
                .padding(.vertical, 80)
            }
        }
    }

    private func corner(icon: String, big: String, small: String, trailing: Bool = false, multicolor: Bool = false, text: Bool = false) -> some View {
        VStack(alignment: trailing ? .trailing : .leading, spacing: 4) {
            Image(systemName: icon).symbolRenderingMode(multicolor ? .multicolor : .monochrome).font(.system(size: 44)).foregroundStyle(tint.light)
            Text(big).font(.system(size: text ? 40 : 84, weight: .semibold, design: .rounded)).lineLimit(2).multilineTextAlignment(trailing ? .trailing : .leading)
            Text(small).font(.system(size: 28, weight: .medium)).opacity(0.7)
        }
        .frame(width: 400, alignment: trailing ? .trailing : .leading)
    }
}

/// The clock beside four panes: weather, the calendar, the sun's power and what is playing.
struct WidgetsFace: View {
    @Environment(AppModel.self) private var model
    let date: Date
    let layout: BoardLayout
    let tint: Tint

    var body: some View {
        WithFacts(layout: layout) { facts in
            ZStack {
                Wallpaper(tint: tint, pattern: layout.faces.first?.pattern ?? "plain")
                HStack(spacing: 36) {
                    Pane(lit: true, ink: tint.ink) {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(date.formatted(.dateTime.weekday(.wide)).uppercased()).font(.system(size: 34, weight: .heavy)).tracking(4).opacity(0.6)
                            Spacer()
                            Text(Format.time(date, hour24: layout.clock24 ?? false)).font(.system(size: 250, weight: .bold, design: .rounded)).monospacedDigit().minimumScaleFactor(0.5).lineLimit(1)
                            Text(date.formatted(.dateTime.month(.wide).day())).font(.system(size: 50, weight: .semibold)).opacity(0.75)
                        }
                    }
                    .frame(width: 760)
                    VStack(spacing: 36) {
                        HStack(spacing: 36) {
                            Pane { WeatherFact(layout: layout) }
                            Pane { EnergyFact(layout: layout, energy: facts.energy) }
                        }
                        HStack(spacing: 36) {
                            Pane { EventsFact(events: facts.events, limit: 2) }
                            Pane { playing }
                        }
                    }
                }
                .padding(70)
            }
        }
    }

    private var playing: some View {
        let player = model.home.live(layout.context.media)
        let title = player?.attributes["media_title"]?.string
        return VStack(alignment: .leading, spacing: 6) {
            Label("Playing", systemImage: "music.note").font(.system(size: 28, weight: .semibold)).opacity(0.75)
            Spacer(minLength: 0)
            Text(title ?? "Nothing playing").font(.system(size: 40, weight: .bold)).lineLimit(2)
            Text(player?.attributes["media_artist"]?.string ?? player?.name ?? "").font(.system(size: 30, weight: .medium)).opacity(0.8).lineLimit(1)
        }
    }
}

/// The time, and under it a line of what matters now.
struct GlanceFace: View {
    @Environment(AppModel.self) private var model
    let date: Date
    let layout: BoardLayout
    let tint: Tint

    var body: some View {
        WithFacts(layout: layout) { facts in
            ZStack {
                LinearGradient(colors: [tint.deep.opacity(0.9), .black], startPoint: .top, endPoint: .bottom)
                VStack(alignment: .leading, spacing: 0) {
                    Text(Format.longDate(date)).font(.system(size: 46, weight: .semibold)).foregroundStyle(tint.light)
                    Text(Format.time(date, hour24: layout.clock24 ?? false)).font(.system(size: 380, weight: .bold, design: .rounded)).monospacedDigit()
                    Spacer()
                    HStack(spacing: 36) {
                        Pane { WeatherFact(layout: layout, size: 90) }
                        Pane { EventsFact(events: facts.events, limit: 2) }
                        Pane { inside }
                    }
                    .frame(height: 330)
                }
                .padding(.horizontal, 90)
                .padding(.vertical, 60)
            }
        }
    }

    private var inside: some View {
        let climate = model.home.live(layout.context.climate)
        return VStack(alignment: .leading, spacing: 6) {
            Label("Inside", systemImage: "house.fill").font(.system(size: 28, weight: .semibold)).opacity(0.75)
            Spacer(minLength: 0)
            Text(Format.degrees(climate?.attributes["current_temperature"])).font(.system(size: 90, weight: .semibold, design: .rounded))
            Text(climate?.name ?? "No thermostat chosen").font(.system(size: 30, weight: .medium)).opacity(0.85).lineLimit(1)
        }
    }
}

/// This month, with today marked, beside what is coming up.
struct CalendarFace: View {
    let date: Date
    let layout: BoardLayout
    let tint: Tint

    var body: some View {
        WithFacts(layout: layout) { facts in
            ZStack {
                Color(hex: 0x141417)
                HStack(alignment: .top, spacing: 90) {
                    month
                    VStack(alignment: .leading, spacing: 30) {
                        Text(Format.time(date, hour24: layout.clock24 ?? false)).font(.system(size: 130, weight: .bold, design: .rounded)).monospacedDigit()
                        EventsFact(events: facts.events, limit: 5)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 110)
                .padding(.vertical, 90)
            }
        }
    }

    private var month: some View {
        let calendar = Calendar.current
        let start = calendar.date(from: calendar.dateComponents([.year, .month], from: date)) ?? date
        let count = calendar.range(of: .day, in: .month, for: date)?.count ?? 30
        let lead = (calendar.component(.weekday, from: start) - calendar.firstWeekday + 7) % 7
        let today = calendar.component(.day, from: date)
        let names = (0..<7).map { calendar.veryShortWeekdaySymbols[($0 + calendar.firstWeekday - 1) % 7] }
        return VStack(alignment: .leading, spacing: 26) {
            Text(date.formatted(.dateTime.month(.wide))).font(.system(size: 80, weight: .heavy)).foregroundStyle(Color(hex: 0xFF453A))
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(108), spacing: 0), count: 7), spacing: 10) {
                ForEach(Array(names.enumerated()), id: \.offset) { index, name in
                    Text(name).font(.system(size: 28, weight: .bold)).opacity(0.5).id("name\(index)")
                }
                ForEach(Array((0..<(lead + count)).map { "day\($0)" }.enumerated()), id: \.element) { cell, _ in
                    let day = cell - lead + 1
                    Text(day > 0 ? "\(day)" : "")
                        .font(.system(size: 42, weight: day == today ? .heavy : .medium, design: .rounded))
                        .frame(width: 88, height: 88)
                        .background(day == today ? Color(hex: 0xFF453A) : .clear, in: Circle())
                }
            }
        }
        .frame(width: 756, alignment: .leading)
    }
}

/// What the sun is making now, and where today's energy went.
struct SolarFace: View {
    @Environment(AppModel.self) private var model
    let date: Date
    let layout: BoardLayout

    /// A power reading as "3.2 kW" or "640 W", whichever unit the sensor reports in.
    static func power(_ entity: Entity?) -> String {
        guard let entity, let value = Double(entity.state) else { return "–" }
        let unit = entity.attributes["unit_of_measurement"]?.string ?? "W"
        let watts = unit.lowercased() == "kw" ? value * 1000 : value
        return watts >= 1000 ? "\(Format.number(watts / 1000)) kW" : "\(Int(watts.rounded())) W"
    }

    var body: some View {
        WithFacts(layout: layout) { facts in
            ZStack {
                LinearGradient(colors: [Color(hex: 0x2A1A05), .black], startPoint: .top, endPoint: .bottom)
                RadialGradient(colors: [Color(hex: 0xFFB020).opacity(0.55), .clear], center: UnitPoint(x: 0.5, y: 0.1), startRadius: 0, endRadius: 800)
                VStack(spacing: 0) {
                    HStack {
                        Label("Solar", systemImage: "sun.max.fill").foregroundStyle(Color(hex: 0xFFD060))
                        Spacer()
                        Text(Format.time(date, hour24: layout.clock24 ?? false)).font(.system(size: 60, weight: .bold, design: .rounded))
                    }
                    .font(.system(size: 44, weight: .semibold))
                    Spacer()
                    Text(Self.power(model.home.live(layout.context.solarPower)))
                        .font(.system(size: 330, weight: .semibold, design: .rounded))
                        .minimumScaleFactor(0.5).lineLimit(1)
                    Text("from the sun right now").font(.system(size: 40, weight: .medium)).opacity(0.75)
                    Spacer()
                    if let energy = facts.energy {
                        HStack(spacing: 30) {
                            figure("Made", energy.solar, "sun.max.fill", 0xFFD060)
                            figure("Used", energy.home, "house.fill", 0xFFFFFF)
                            figure("From the grid", energy.gridIn, "bolt.fill", 0x7FB5FF)
                            figure("To the grid", energy.gridOut, "arrow.up.right", 0x6FE39A)
                            figure("Battery", energy.batteryOut, "battery.75percent", 0xC9A6FF)
                        }
                        .frame(height: 210)
                    }
                }
                .padding(.horizontal, 100)
                .padding(.vertical, 70)
            }
        }
    }

    private func figure(_ name: String, _ value: Double, _ icon: String, _ color: UInt32) -> some View {
        Pane {
            VStack(alignment: .leading, spacing: 2) {
                Label(name, systemImage: icon).font(.system(size: 26, weight: .semibold)).foregroundStyle(Color(hex: color))
                Spacer(minLength: 0)
                Text(Format.number(value)).font(.system(size: 64, weight: .semibold, design: .rounded))
                Text("kWh today").font(.system(size: 22, weight: .medium)).opacity(0.6)
            }
        }
    }
}

/// Two halves: the clock in the home's color, and the day beside it.
struct DuoFace: View {
    let date: Date
    let layout: BoardLayout
    let tint: Tint

    var body: some View {
        WithFacts(layout: layout) { facts in
            HStack(spacing: 0) {
                ZStack {
                    LinearGradient(colors: [tint.light, tint.deep], startPoint: .topLeading, endPoint: .bottomTrailing)
                    VStack(spacing: 0) {
                        Text(Format.time(date, hour24: layout.clock24 ?? false)).font(.system(size: 300, weight: .bold, design: .rounded)).monospacedDigit().minimumScaleFactor(0.5).lineLimit(1)
                        Text(Format.longDate(date)).font(.system(size: 44, weight: .semibold)).opacity(0.85)
                    }
                    .padding(60)
                    .modifier(Drift(date: date))
                }
                ZStack {
                    Color(hex: 0x111114)
                    VStack(alignment: .leading, spacing: 50) {
                        WeatherFact(layout: layout, size: 150).frame(height: 360)
                        Rectangle().fill(.white.opacity(0.15)).frame(height: 2)
                        EventsFact(events: facts.events, limit: 3)
                    }
                    .padding(90)
                }
            }
        }
    }
}

/// Tall, narrow figures the height of the screen, with the day beside them.
struct TallFace: View {
    @Environment(AppModel.self) private var model
    let date: Date
    let layout: BoardLayout
    let tint: Tint

    var body: some View {
        WithFacts(layout: layout) { facts in
            ZStack {
                Color.black
                HStack(alignment: .center, spacing: 80) {
                    Text(Format.time(date, hour24: layout.clock24 ?? false))
                        .font(.system(size: 620, weight: .bold).width(.compressed))
                        .monospacedDigit()
                        .foregroundStyle(LinearGradient(colors: [.white, tint.light], startPoint: .top, endPoint: .bottom))
                        .minimumScaleFactor(0.4).lineLimit(1)
                        .layoutPriority(1)
                    VStack(alignment: .leading, spacing: 22) {
                        Text(date.formatted(.dateTime.weekday(.wide)).uppercased()).font(.system(size: 44, weight: .heavy)).tracking(4).foregroundStyle(tint.light)
                        Text(date.formatted(.dateTime.month(.wide).day())).font(.system(size: 60, weight: .bold))
                        if let weather = model.home.live(layout.context.weather) {
                            Label {
                                Text("\(Format.degrees(weather.attributes["temperature"])) \(Format.condition(weather.state))")
                            } icon: {
                                Image(systemName: Format.weatherSymbol(weather.state)).symbolRenderingMode(.multicolor)
                            }
                            .font(.system(size: 40, weight: .medium)).opacity(0.85)
                        }
                        if let next = facts.events.first {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(next.title).font(.system(size: 36, weight: .bold)).lineLimit(2)
                                Text(Format.when(next)).font(.system(size: 28, weight: .medium)).opacity(0.7)
                            }
                            .padding(.top, 16)
                        }
                    }
                    .frame(width: 440, alignment: .leading)
                }
                .padding(.horizontal, 90)
                .modifier(Drift(date: date))
            }
        }
    }
}

/// Slow curtains of light behind thin figures.
struct AuroraFace: View {
    let date: Date
    let tint: Tint
    let hour24: Bool

    var body: some View {
        let beat = date.timeIntervalSince1970 / 40
        ZStack {
            Color(hex: 0x03040C)
            ForEach(0..<4, id: \.self) { index in
                let turn = beat + Double(index) * 1.7
                let colors: [Color] = [Color(hex: 0x34E3B0), tint.light, Color(hex: 0x7A5CFF), Color(hex: 0x1FB6FF)]
                Ellipse()
                    .fill(colors[index].opacity(0.55))
                    .frame(width: 1100, height: 520)
                    .rotationEffect(.degrees(sin(turn) * 25 - 12))
                    .offset(x: sin(turn * 1.3) * 520, y: cos(turn * 0.9) * 220 - 80)
                    .blur(radius: 140)
            }
            .animation(.linear(duration: 1), value: date)
            VStack(spacing: 6) {
                Text(Format.time(date, hour24: hour24)).font(.system(size: 360, weight: .thin, design: .rounded)).monospacedDigit()
                Text(Format.longDate(date)).font(.system(size: 44, weight: .medium)).opacity(0.85)
            }
            .shadow(color: .black.opacity(0.35), radius: 24)
            .modifier(Drift(date: date))
        }
    }
}

import SwiftUI

/// One tile: what a widget shows on the home face.
struct TileView: View {
    @Environment(AppModel.self) private var model
    let widget: Widget
    let layout: BoardLayout
    let tint: Tint
    let glass: Glass
    let focused: Bool

    /// A scene has no real state (Home Assistant reports when it last ran, or "unknown"), so it
    /// counts as reachable whenever it exists.
    private var entity: Entity? {
        widget.type == "scene"
            ? model.home.entity(widget.entity).flatMap { $0.state == "unavailable" ? nil : $0 }
            : model.home.live(widget.entity)
    }
    private var title: String { widget.name ?? model.home.entity(widget.entity)?.name ?? "" }

    /// Lit tiles turn white: a light or fan that is on.
    private var lit: Bool {
        guard let entity else { return false }
        switch widget.type {
        case "light", "fan": return entity.state == "on"
        default: return false
        }
    }

    private var analogClock: Bool { widget.type == "clock" && (widget.style ?? "analog") != "digital" && widget.style != "date" && widget.style != "words" }

    var body: some View {
        TileChrome(lit: lit, ink: tint.ink, glass: glass, bare: analogClock, focused: focused) {
            content
        }
    }

    @ViewBuilder
    private var content: some View {
        switch widget.type {
        case "clock": ClockTile(style: widget.style ?? "analog")
        case "climate": ClimateTile(entity: entity, title: title, style: widget.style ?? "reading", wide: widget.w > 1, tall: widget.h > 1)
        case "energy": EnergyTile(title: widget.name ?? "Energy", tall: widget.h > 1)
        case "weather": WeatherTile(entity: model.home.live(widget.entity ?? layout.context.weather), wide: widget.w > 1, tall: widget.h > 1)
        case "list": ListTile(entityID: widget.entity, title: title, tall: widget.h > 1)
        case "calendar": CalendarTile(entityID: widget.entity)
        case "camera": CameraTile(entityID: widget.entity, title: title)
        case "media": MediaTile(entity: entity, title: title)
        default: SimpleTile(symbol: symbol, title: title, state: stateText)
        }
    }

    private var symbol: String {
        switch widget.type {
        case "light": return "lightbulb.fill"
        case "lock": return entity?.state == "unlocked" ? "lock.open.fill" : "lock.fill"
        case "cover": return entity?.state == "open" ? "door.garage.open" : "door.garage.closed"
        case "fan": return "fan.fill"
        case "vacuum": return "robotic.vacuum.fill"
        case "scene": return sceneSymbol
        case "remote": return "appletvremote.gen4.fill"
        default: return "square.grid.2x2.fill"
        }
    }

    /// A scene named for the night or the morning gets a moon or a sun.
    private var sceneSymbol: String {
        let words = title.lowercased()
        if words.contains("night") || words.contains("off") || words.contains("sleep") { return "moon.fill" }
        if words.contains("morning") || words.contains("on") || words.contains("day") { return "sun.max.fill" }
        return "sparkles"
    }

    private var stateText: String {
        guard let entity else { return widget.entity == nil ? "" : "Unavailable" }
        switch widget.type {
        case "light":
            guard entity.state == "on" else { return "Off" }
            if let brightness = entity.attributes["brightness"]?.double { return "\(Int((brightness / 255 * 100).rounded()))%" }
            return "On"
        case "fan":
            guard entity.state == "on" else { return "Off" }
            if let speed = entity.attributes["percentage"]?.double { return "\(Int(speed.rounded()))%" }
            return "On"
        case "scene": return "Scene"
        case "remote": return entity.state == "on" ? "Remote" : "Asleep"
        case "vacuum":
            let battery = entity.attributes["battery_level"]?.double.map { " · \(Int($0))%" } ?? ""
            return Format.condition(entity.state) + battery
        default:
            return Format.condition(entity.state)
        }
    }
}

/// Icon, name and state: the shape of most tiles.
struct SimpleTile: View {
    let symbol: String
    let title: String
    let state: String

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: symbol)
                .font(.system(size: 50, weight: .semibold))
                .frame(height: 56)
            VStack(spacing: 3) {
                Text(title)
                    .font(.system(size: 27, weight: .bold))
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.75)
                Text(state)
                    .font(.system(size: 25))
                    .opacity(0.75)
                    .lineLimit(1)
            }
        }
        .padding(16)
    }
}

/// The clock, in the style chosen for the widget: a dial, or the time in figures.
struct ClockTile: View {
    @Environment(AppModel.self) private var model
    let style: String

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { moment in
            switch style {
            case "digital", "words":
                VStack(spacing: 4) {
                    Text(moment.date.formatted(.dateTime.weekday(.wide)))
                        .font(.system(size: 25, weight: .semibold))
                        .opacity(0.75)
                    // with a 12-hour clock, which half of the day it is
                    (Text(Format.time(moment.date, hour24: model.layout?.clock24 ?? false))
                        .font(.system(size: 68, weight: .semibold, design: .rounded))
                     + Text((model.layout?.clock24 ?? false) ? "" : " " + moment.date.formatted(.dateTime.hour(.defaultDigits(amPM: .abbreviated))).filter { $0.isLetter })
                        .font(.system(size: 26, weight: .semibold, design: .rounded)))
                        .monospacedDigit()
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                }
                .padding(14)
            case "date":
                VStack(spacing: 0) {
                    Text(moment.date.formatted(.dateTime.weekday(.wide)))
                        .font(.system(size: 25, weight: .semibold))
                        .opacity(0.75)
                    Text(moment.date.formatted(.dateTime.day()))
                        .font(.system(size: 92, weight: .semibold, design: .rounded))
                        .minimumScaleFactor(0.6)
                    Text(Format.time(moment.date, hour24: model.layout?.clock24 ?? false))
                        .font(.system(size: 26, weight: .semibold))
                        .opacity(0.85)
                }
                .padding(10)
            default:
                Dial(date: moment.date, numerals: style == "numerals")
                    .padding(6)
            }
        }
    }

    /// A round piece of glass with ticks and three hands.
    private struct Dial: View {
        let date: Date
        let numerals: Bool

        var body: some View {
            Canvas { context, size in
                let side = min(size.width, size.height)
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let radius = side / 2
                let face = Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: side, height: side))
                context.fill(face, with: .linearGradient(Gradient(colors: [.white.opacity(0.3), .white.opacity(0.08)]), startPoint: CGPoint(x: center.x - radius, y: center.y - radius), endPoint: CGPoint(x: center.x + radius, y: center.y + radius)))
                context.stroke(face, with: .color(.white.opacity(0.55)), lineWidth: 1.5)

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
                for hour in 0..<12 where !(numerals && hour % 3 == 0) {
                    line(Double(hour) / 12, from: 0.76, to: 0.9, width: side * 0.022)
                }
                if numerals {
                    for (hour, text) in [(0, "12"), (3, "3"), (6, "6"), (9, "9")] {
                        context.draw(Text(text).font(.system(size: side * 0.17, weight: .bold, design: .rounded)).foregroundStyle(.white), at: point(Double(hour) / 12, 0.74))
                    }
                }
                let calendar = Calendar.current
                let second = Double(calendar.component(.second, from: date))
                let minute = Double(calendar.component(.minute, from: date)) + second / 60
                let hour = Double(calendar.component(.hour, from: date) % 12) + minute / 60
                line(hour / 12, from: 0, to: 0.5, width: side * 0.042)
                line(minute / 60, from: 0, to: 0.8, width: side * 0.03)
                line(second / 60, from: -0.14, to: 0.86, width: side * 0.008)
                context.fill(Path(ellipseIn: CGRect(x: center.x - side * 0.024, y: center.y - side * 0.024, width: side * 0.048, height: side * 0.048)), with: .color(.white))
            }
            .aspectRatio(1, contentMode: .fit)
        }
    }
}

struct ClimateTile: View {
    let entity: Entity?
    let title: String
    /// "reading" is the number alone; "dial" draws where it sits in the thermostat's range;
    /// "both" shows what is set beside what the room reads. As the web app has them.
    var style = "reading"
    var wide = true
    var tall = true

    private var target: Double? { entity?.attributes["temperature"]?.double }
    private var inside: Double? { entity?.attributes["current_temperature"]?.double }
    private var shown: Double? { target ?? inside }

    var body: some View {
        Group {
            if wide && tall {
                // Large: the reading above; below it the arrows either side of the name.
                VStack(spacing: 0) {
                    reading(210).frame(maxHeight: .infinity)
                    HStack {
                        arrow("chevron.down")
                        Spacer()
                        label(.center)
                        Spacer()
                        arrow("chevron.up")
                    }
                }
                .padding(.horizontal, 30)
                .padding(.vertical, 26)
            } else if wide {
                // Wide: the reading on the left, the name beside it, the arrows at the end.
                HStack(spacing: 24) {
                    reading(110).frame(maxHeight: .infinity)
                    label(.leading)
                    Spacer(minLength: 0)
                    arrow("chevron.down")
                    arrow("chevron.up")
                }
                .padding(.horizontal, 30)
                .padding(.vertical, 16)
            } else if tall {
                // Tall: the reading, the name, then the arrows side by side.
                VStack(spacing: 12) {
                    reading(150).frame(maxHeight: .infinity)
                    label(.center)
                    HStack(spacing: 60) {
                        arrow("chevron.down")
                        arrow("chevron.up")
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 24)
            } else {
                // Small: the reading and its name. The arrows are on its card.
                VStack(spacing: 4) {
                    reading(96).frame(maxHeight: .infinity)
                    label(.center)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 16)
            }
        }
    }

    private func arrow(_ name: String) -> some View {
        Image(systemName: name).font(.system(size: 30, weight: .bold)).opacity(target == nil ? 0.35 : 1)
    }

    private func label(_ alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(title).font(.system(size: wide || tall ? 28 : 24, weight: .bold)).lineLimit(1)
            Text(style == "both" && target != nil ? detail.components(separatedBy: " · ")[0] : detail)
                .font(.system(size: wide || tall ? 25 : 21)).opacity(0.75).lineLimit(1)
        }
        .minimumScaleFactor(0.7)
    }

    @ViewBuilder
    private func reading(_ size: CGFloat) -> some View {
        let number = Text(shown.map { "\(Int($0.rounded()))" } ?? "--")
        switch style {
        case "dial":
            // three quarters of a circle, open at the bottom, filled to where the reading sits
            let low = entity?.attributes["min_temp"]?.double ?? 50
            let high = entity?.attributes["max_temp"]?.double ?? 90
            let share = shown.map { high > low ? min(1, max(0, ($0 - low) / (high - low))) : 0 } ?? 0
            let action = entity?.attributes["hvac_action"]?.string
            let color: Color = action == "heating" ? Color(hex: 0xFF9F0A) : action == "cooling" ? Color(hex: 0x64D2FF) : .primary
            let width = max(8, size * 0.075)
            ZStack {
                Circle().trim(from: 0, to: 0.75).stroke(.primary.opacity(0.22), style: StrokeStyle(lineWidth: width, lineCap: .round))
                Circle().trim(from: 0, to: 0.75 * share).stroke(color, style: StrokeStyle(lineWidth: width, lineCap: .round))
            }
            .rotationEffect(.degrees(135))
            .aspectRatio(1, contentMode: .fit)
            .padding(width / 2)
            .overlay(number.font(.system(size: size * 0.55, weight: .medium, design: .rounded)).minimumScaleFactor(0.3).lineLimit(1).padding(size * 0.16))
        case "both" where target != nil && inside != nil && (wide || tall):
            HStack(alignment: .center, spacing: 26) {
                number.font(.system(size: size, weight: .medium, design: .rounded)).minimumScaleFactor(0.4).lineLimit(1)
                VStack(alignment: .leading, spacing: 0) {
                    Text("\(Int((inside ?? 0).rounded()))°").font(.system(size: size * 0.3, weight: .semibold, design: .rounded))
                    Text("inside").font(.system(size: max(20, size * 0.13))).opacity(0.75)
                }
            }
        default:
            number.font(.system(size: size, weight: .medium, design: .rounded)).minimumScaleFactor(0.4).lineLimit(1)
        }
    }

    private var detail: String {
        guard let entity else { return "Unavailable" }
        let action = entity.attributes["hvac_action"]?.string ?? entity.state
        let inside = target != nil ? (self.inside.map { " · \(Int($0.rounded()))° inside" } ?? "") : ""
        return Format.condition(action) + inside
    }
}

/// What is playing, with the transport beneath it. Pressing plays or pauses.
struct MediaTile: View {
    let entity: Entity?
    let title: String

    var body: some View {
        let playing = entity?.state == "playing"
        VStack(spacing: 18) {
            VStack(spacing: 2) {
                Text(playing ? (entity?.attributes["media_title"]?.string ?? "Playing") : "Not playing")
                    .font(.system(size: 28, weight: .bold))
                    .lineLimit(1)
                Text(title)
                    .font(.system(size: 25))
                    .opacity(0.75)
                    .lineLimit(1)
            }
            HStack(spacing: 44) {
                Image(systemName: "backward.fill").font(.system(size: 30))
                Image(systemName: playing ? "pause.fill" : "play.fill").font(.system(size: 42))
                Image(systemName: "forward.fill").font(.system(size: 30))
            }
        }
        .padding(18)
    }
}

struct WeatherTile: View {
    let entity: Entity?
    let wide: Bool
    let tall: Bool

    var body: some View {
        if let entity {
            Group {
                if wide && tall {
                    // As much as the tile has room for, tried from fullest to barest.
                    ViewThatFits(in: .vertical) {
                        large(entity, facts: true, lows: true)
                        large(entity, facts: true, lows: false)
                        large(entity, facts: false, lows: false)
                        header(entity)
                    }
                } else {
                    header(entity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: wide ? .topLeading : .center)
            .padding(22)
        } else {
            SimpleTile(symbol: "cloud.sun.fill", title: "Weather", state: "Choose a place in Settings")
        }
    }

    private func header(_ entity: Entity) -> some View {
        HStack(spacing: 16) {
            Image(systemName: Format.weatherSymbol(entity.state))
                .symbolRenderingMode(.multicolor)
                .font(.system(size: 54))
            Text(Format.degrees(entity.attributes["temperature"]))
                .font(.system(size: 66, weight: .semibold, design: .rounded))
            if wide {
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 2) {
                    Text(entity.name).font(.system(size: 26, weight: .bold)).lineLimit(1)
                    Text(Format.condition(entity.state)).font(.system(size: 23)).opacity(0.75).lineLimit(1)
                }
            }
        }
    }

    private func large(_ entity: Entity, facts: Bool, lows: Bool) -> some View {
        let days = Array((entity.attributes["forecast"]?.array ?? []).dropFirst().prefix(5))
        return VStack(alignment: .leading, spacing: 14) {
            header(entity)
            if facts {
                HStack {
                    fact("Feels like", Format.degrees(entity.attributes["apparent_temperature"]))
                    Spacer()
                    fact("Humidity", entity.attributes["humidity"]?.double.map { "\(Int($0))%" } ?? "--")
                    Spacer()
                    fact("Wind", entity.attributes["wind_speed"]?.double.map { "\(Int($0)) \(entity.attributes["wind_speed_unit"]?.string ?? "")" } ?? "--")
                }
                .padding(.vertical, 10)
                .overlay(alignment: .top) { Rectangle().fill(.white.opacity(0.16)).frame(height: 1) }
                .overlay(alignment: .bottom) { Rectangle().fill(.white.opacity(0.16)).frame(height: 1) }
            }
            if !days.isEmpty {
                HStack {
                    ForEach(Array(days.enumerated()), id: \.offset) { index, day in
                        if index > 0 { Spacer(minLength: 0) }
                        VStack(spacing: 4) {
                            Text(weekday(day["date"]?.string)).font(.system(size: 22, weight: .semibold)).opacity(0.75)
                            Image(systemName: Format.weatherSymbol(day["condition"]?.string ?? "")).symbolRenderingMode(.multicolor).font(.system(size: 28))
                            Text(Format.degrees(day["high"])).font(.system(size: 24, weight: .semibold))
                            if lows { Text(Format.degrees(day["low"])).font(.system(size: 22)).opacity(0.65) }
                        }
                    }
                }
            }
        }
    }

    private func fact(_ name: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(name).font(.system(size: 21, weight: .semibold)).opacity(0.72)
            Text(value).font(.system(size: 31, weight: .semibold, design: .rounded))
        }
    }

    private func weekday(_ date: String?) -> String {
        guard let date, let parsed = try? Date(date + "T12:00:00Z", strategy: .iso8601) else { return "" }
        return parsed.formatted(.dateTime.weekday(.abbreviated))
    }
}

/// Today's energy. Two rows tall, it draws where the energy went: solar at the top, the grid
/// and the home either side, the battery below, joined in the colors of each flow.
struct EnergyTile: View {
    @Environment(AppModel.self) private var model
    let title: String
    let tall: Bool
    @State private var day: EnergyDay?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            VStack(alignment: .leading, spacing: 0) {
                Text(title).font(.system(size: 28, weight: .bold))
                Text("Today").font(.system(size: 24)).opacity(0.75)
            }
            if let day {
                if tall {
                    Flow(day: day)
                } else {
                    Spacer(minLength: 0)
                    HStack {
                        figure(day.solar, "Solar"); Spacer()
                        figure(day.home, "Home"); Spacer()
                        figure(day.gridIn, "From grid"); Spacer()
                        figure(day.gridOut, "To grid")
                    }
                }
            } else {
                Spacer(minLength: 0)
                Text("Reading…").font(.system(size: 24)).opacity(0.6)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(24)
        .task {
            while !Task.isCancelled {
                if let api = model.api, let fresh = try? await api.energy() { day = fresh }
                try? await Task.sleep(for: .seconds(300))
            }
        }
    }

    private func figure(_ value: Double, _ name: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(Format.number(value)).font(.system(size: 40, weight: .bold, design: .rounded))
            Text(name).font(.system(size: 21, weight: .semibold)).opacity(0.75)
        }
    }

    private struct Flow: View {
        let day: EnergyDay
        private let solar = Color(hex: 0xFFB340)
        private let grid = Color(hex: 0x6E9BFF)
        private let battery = Color(hex: 0x5DD6B4)
        private let pink = Color(hex: 0xFF7EB6)
        private let purple = Color(hex: 0xB98CFF)

        var body: some View {
            GeometryReader { geometry in
                let size = geometry.size
                let node = min(size.width, size.height) * 0.27
                let top = CGPoint(x: size.width / 2, y: node * 0.62)
                let left = CGPoint(x: size.width * 0.5 - node * 1.55, y: size.height * 0.56)
                let right = CGPoint(x: size.width * 0.5 + node * 1.55, y: size.height * 0.56)
                let bottom = CGPoint(x: size.width / 2, y: size.height - node * 0.78)
                ZStack {
                    Canvas { context, _ in
                        func curve(_ from: CGPoint, _ to: CGPoint, _ control: CGPoint, _ color: Color) {
                            var path = Path()
                            path.move(to: from)
                            path.addQuadCurve(to: to, control: control)
                            context.stroke(path, with: .color(color), lineWidth: 3)
                        }
                        let r = node / 2
                        curve(CGPoint(x: top.x - r * 0.5, y: top.y + r * 0.85), CGPoint(x: left.x + r, y: left.y - r * 0.2), CGPoint(x: top.x - r * 0.6, y: left.y - r * 0.2), purple)
                        curve(CGPoint(x: top.x + r * 0.5, y: top.y + r * 0.85), CGPoint(x: right.x - r, y: right.y - r * 0.2), CGPoint(x: top.x + r * 0.6, y: right.y - r * 0.2), solar)
                        curve(CGPoint(x: top.x, y: top.y + r), CGPoint(x: bottom.x, y: bottom.y - r), CGPoint(x: top.x, y: (top.y + bottom.y) / 2), pink)
                        curve(CGPoint(x: left.x + r, y: left.y + r * 0.1), CGPoint(x: right.x - r, y: right.y + r * 0.1), CGPoint(x: size.width / 2, y: left.y + r * 0.1), grid)
                        curve(CGPoint(x: bottom.x + r * 0.5, y: bottom.y - r * 0.85), CGPoint(x: right.x - r, y: right.y + r * 0.35), CGPoint(x: bottom.x + r * 0.6, y: right.y + r * 0.35), battery)
                    }
                    bubble(at: top, size: node, color: solar, lines: [Format.number(day.solar)], unit: "kWh", name: "Solar", above: true)
                    bubble(at: left, size: node, color: grid, lines: ["↓ " + Format.number(day.gridIn), "↑ " + Format.number(day.gridOut)], unit: nil, name: "Grid", above: false)
                    bubble(at: right, size: node, color: .white, lines: [Format.number(day.home)], unit: "kWh", name: "Home", above: false)
                    bubble(at: bottom, size: node, color: battery, lines: ["↓ " + Format.number(day.batteryIn), "↑ " + Format.number(day.batteryOut)], unit: nil, name: "Battery", above: false)
                }
            }
        }

        private func bubble(at point: CGPoint, size: CGFloat, color: Color, lines: [String], unit: String?, name: String, above: Bool) -> some View {
            ZStack {
                Circle().fill(Color.black.opacity(0.22))
                Circle().strokeBorder(color, lineWidth: 3.5)
                VStack(spacing: -2) {
                    ForEach(lines, id: \.self) { line in
                        Text(line).font(.system(size: size * (lines.count > 1 ? 0.2 : 0.27), weight: .bold, design: .rounded))
                    }
                    if let unit { Text(unit).font(.system(size: size * 0.15, weight: .semibold)).opacity(0.8) }
                }
            }
            .frame(width: size, height: size)
            .overlay(alignment: above ? .top : .bottom) {
                Text(name)
                    .font(.system(size: size * 0.17, weight: .semibold))
                    .fixedSize()
                    .offset(y: above ? -size * 0.24 : size * 0.24)
            }
            .position(point)
        }
    }
}

struct ListTile: View {
    @Environment(AppModel.self) private var model
    let entityID: String?
    let title: String
    let tall: Bool
    @State private var items: [ListItem] = []

    var body: some View {
        let open = items.filter { !$0.done }
        let shown = Array((open + items.filter(\.done)).prefix(tall ? 6 : 2))
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                Image(systemName: "list.bullet").font(.system(size: 30, weight: .bold))
                VStack(alignment: .leading, spacing: 0) {
                    Text(title).font(.system(size: 27, weight: .bold)).lineLimit(1)
                    Text(open.isEmpty ? "All done" : "\(open.count) to get").font(.system(size: 23)).opacity(0.75)
                }
            }
            ForEach(shown) { item in
                HStack(spacing: 14) {
                    Image(systemName: item.done ? "circle.fill" : "circle").font(.system(size: 28))
                    Text(item.title)
                        .font(.system(size: 27, weight: .semibold))
                        .strikethrough(item.done)
                        .opacity(item.done ? 0.6 : 1)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(24)
        .task(id: entityID) {
            while !Task.isCancelled {
                if let api = model.api, let entityID, let fresh = try? await api.list(entityID) { items = fresh }
                try? await Task.sleep(for: .seconds(60))
            }
        }
    }
}

struct CalendarTile: View {
    @Environment(AppModel.self) private var model
    let entityID: String?
    @State private var events: [CalendarEvent] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Upcoming", systemImage: "calendar")
                .font(.system(size: 27, weight: .bold))
            if events.isEmpty {
                Text("Nothing coming up").font(.system(size: 24)).opacity(0.7)
            }
            ForEach(Array(events.prefix(3).enumerated()), id: \.offset) { _, event in
                HStack {
                    Text(event.title).font(.system(size: 26, weight: .semibold)).lineLimit(1)
                    Spacer(minLength: 12)
                    Text(Format.when(event)).font(.system(size: 24)).opacity(0.75).lineLimit(1)
                }
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(24)
        .task(id: entityID) {
            while !Task.isCancelled {
                if let api = model.api, let entityID, let fresh = try? await api.events(entityID) { events = fresh }
                try? await Task.sleep(for: .seconds(300))
            }
        }
    }
}

/// A camera's picture, refreshed on a beat. The last picture stays up while the next loads,
/// so it never blinks to black.
struct CameraPicture: View {
    @Environment(AppModel.self) private var model
    let entityID: String?
    let every: Double
    let fill: Bool
    @State private var picture: UIImage?

    var body: some View {
        ZStack {
            Color.black
            if let picture {
                Image(uiImage: picture)
                    .resizable()
                    .aspectRatio(contentMode: fill ? .fill : .fit)
            } else if model.inDemo {
                // The demo home has no cameras to ask: a stand-in scene.
                LinearGradient(colors: [Color(hex: 0x4B6E8E), Color(hex: 0x2F4A3A), Color(hex: 0x1D2B22)], startPoint: .top, endPoint: .bottom)
                Image(systemName: "video.fill").font(.system(size: 54)).foregroundStyle(.white.opacity(0.35))
            }
        }
        .task(id: entityID) {
            while !Task.isCancelled {
                if let api = model.api, api.demo == nil, let entityID {
                    let url = api.cameraStill(entityID, tick: Int(Date.now.timeIntervalSince1970 * 10))
                    if let (data, _) = try? await URLSession.shared.data(from: url), let image = UIImage(data: data) { picture = image }
                }
                try? await Task.sleep(for: .seconds(every))
            }
        }
    }
}

struct CameraTile: View {
    let entityID: String?
    let title: String

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            CameraPicture(entityID: entityID, every: 5, fill: true)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
            Text(title)
                .font(.system(size: 23, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(.black.opacity(0.5), in: Capsule())
                .padding(16)
        }
    }
}

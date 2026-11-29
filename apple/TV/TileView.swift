import SwiftUI

/// One tile: what it shows, and what pressing it does.
struct TileView: View {
    @Environment(AppModel.self) private var model
    let widget: Widget
    let layout: BoardLayout
    let tint: Tint

    @State private var confirming = false
    @State private var adjusting = false

    /// A scene has no real state (Home Assistant reports when it last ran, or "unknown"), so it
    /// counts as reachable whenever it exists.
    private var entity: Entity? {
        widget.type == "scene" ? model.home.entity(widget.entity).flatMap { $0.state == "unavailable" ? nil : $0 } : model.home.live(widget.entity)
    }
    private var title: String { widget.name ?? model.home.entity(widget.entity)?.name ?? "" }

    /// Lit tiles turn white: a light or fan that is on, a door that is open.
    private var lit: Bool {
        guard let entity else { return false }
        switch widget.type {
        case "light", "fan": return entity.state == "on"
        case "lock": return entity.state == "unlocked"
        case "cover": return entity.state == "open"
        case "media": return entity.state == "playing"
        case "vacuum": return entity.state == "cleaning"
        default: return false
        }
    }

    var body: some View {
        Button(action: press) {
            content
        }
        .buttonStyle(TileStyle(lit: lit, ink: tint.ink))
        .alert(confirmTitle, isPresented: $confirming) {
            Button(confirmAction, role: .destructive, action: confirmed)
            Button("Cancel", role: .cancel) {}
        }
        .sheet(isPresented: $adjusting) {
            if let id = widget.entity { ClimateSheet(entityID: id, title: title) }
        }
    }

    // MARK: Pressing

    private func press() {
        model.touch()
        guard let entity else { return }
        switch widget.type {
        case "light", "fan": model.home.call(entity.id, "toggle")
        case "scene": model.home.call(entity.id, "turn_on")
        case "media": model.home.call(entity.id, "media_play_pause")
        case "vacuum": model.home.call(entity.id, entity.state == "cleaning" ? "return_to_base" : "start")
        // Securing is one press. Opening a door or unlocking asks first.
        case "lock": if entity.state == "locked" { confirming = true } else { model.home.call(entity.id, "lock") }
        case "cover": if entity.state == "closed" { confirming = true } else { model.home.call(entity.id, "close_cover") }
        case "climate": adjusting = true
        default: break
        }
    }

    private var confirmTitle: String { widget.type == "lock" ? "Unlock \(title)?" : "Open \(title)?" }
    private var confirmAction: String { widget.type == "lock" ? "Unlock" : "Open" }

    private func confirmed() {
        guard let id = widget.entity else { return }
        model.home.call(id, widget.type == "lock" ? "unlock" : "open_cover")
    }

    // MARK: Showing

    @ViewBuilder
    private var content: some View {
        switch widget.type {
        case "clock": ClockTile()
        case "climate": ClimateTile(entity: entity, title: title)
        case "energy": EnergyTile(title: widget.name ?? "Energy")
        case "weather": WeatherTile(entity: model.home.live(widget.entity ?? layout.context.weather), wide: widget.w > 1)
        case "list": ListTile(entityID: widget.entity, title: title)
        case "calendar": CalendarTile(entityID: widget.entity)
        case "camera": CameraTile(entityID: widget.entity, title: title)
        default: SimpleTile(symbol: symbol, title: title, state: stateText)
        }
    }

    private var symbol: String {
        switch widget.type {
        case "light": return lit ? "lightbulb.fill" : "lightbulb"
        case "lock": return entity?.state == "unlocked" ? "lock.open.fill" : "lock.fill"
        case "cover": return "door.garage.closed"
        case "fan": return "fan.fill"
        case "vacuum": return "robotic.vacuum.fill"
        case "scene": return "sparkles"
        case "media": return entity?.state == "playing" ? "pause.fill" : "play.fill"
        default: return "square.grid.2x2.fill"
        }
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
        case "media":
            if entity.state == "playing", let song = entity.attributes["media_title"]?.string { return song }
            return entity.state == "playing" ? "Playing" : "Not playing"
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
        VStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 52, weight: .semibold))
            VStack(spacing: 2) {
                Text(title)
                    .font(.system(size: 29, weight: .bold))
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.75)
                Text(state)
                    .font(.system(size: 26))
                    .opacity(0.75)
                    .lineLimit(1)
            }
        }
        .padding(18)
    }
}

struct ClockTile: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { moment in
            VStack(spacing: 4) {
                Text(moment.date.formatted(.dateTime.weekday(.wide)))
                    .font(.system(size: 26, weight: .semibold))
                    .opacity(0.75)
                Text(Format.time(moment.date, hour24: model.layout?.clock24 ?? false))
                    .font(.system(size: 68, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
            }
            .padding(14)
        }
    }
}

struct ClimateTile: View {
    let entity: Entity?
    let title: String

    var body: some View {
        VStack(spacing: 6) {
            Text(Format.degrees(entity?.attributes["temperature"] ?? entity?.attributes["current_temperature"]).replacingOccurrences(of: "°", with: ""))
                .font(.system(size: 190, weight: .medium, design: .rounded))
                .minimumScaleFactor(0.4)
                .lineLimit(1)
            Text(title)
                .font(.system(size: 30, weight: .bold))
                .lineLimit(1)
            Text(detail)
                .font(.system(size: 26))
                .opacity(0.75)
                .lineLimit(1)
        }
        .padding(22)
    }

    private var detail: String {
        guard let entity else { return "Unavailable" }
        let action = entity.attributes["hvac_action"]?.string ?? entity.state
        let inside = entity.attributes["current_temperature"]?.double.map { " · \(Int($0.rounded()))° inside" } ?? ""
        return Format.condition(action) + inside
    }
}

struct WeatherTile: View {
    let entity: Entity?
    let wide: Bool

    var body: some View {
        if let entity {
            HStack(spacing: 26) {
                HStack(spacing: 16) {
                    Image(systemName: Format.weatherSymbol(entity.state))
                        .symbolRenderingMode(.multicolor)
                        .font(.system(size: 60))
                    VStack(alignment: .leading, spacing: 0) {
                        Text(Format.degrees(entity.attributes["temperature"]))
                            .font(.system(size: 64, weight: .semibold, design: .rounded))
                        Text(Format.condition(entity.state))
                            .font(.system(size: 24))
                            .opacity(0.75)
                            .lineLimit(1)
                    }
                }
                if wide, let days = entity.attributes["forecast"]?.array {
                    Spacer(minLength: 0)
                    ForEach(Array(days.dropFirst().prefix(3).enumerated()), id: \.offset) { _, day in
                        VStack(spacing: 6) {
                            Text(weekday(day["date"]?.string))
                                .font(.system(size: 22, weight: .semibold))
                                .opacity(0.75)
                            Image(systemName: Format.weatherSymbol(day["condition"]?.string ?? ""))
                                .symbolRenderingMode(.multicolor)
                                .font(.system(size: 30))
                            Text(Format.degrees(day["high"]))
                                .font(.system(size: 24, weight: .semibold))
                        }
                    }
                }
            }
            .padding(24)
        } else {
            SimpleTile(symbol: "cloud.sun.fill", title: "Weather", state: "Choose a place in Settings")
        }
    }

    private func weekday(_ date: String?) -> String {
        guard let date, let parsed = try? Date(date + "T12:00:00Z", strategy: .iso8601) else { return "" }
        return parsed.formatted(.dateTime.weekday(.abbreviated))
    }
}

struct EnergyTile: View {
    @Environment(AppModel.self) private var model
    let title: String
    @State private var day: EnergyDay?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 0) {
                Text(title).font(.system(size: 30, weight: .bold))
                Text("Today").font(.system(size: 24)).opacity(0.75)
            }
            Spacer(minLength: 0)
            if let day {
                Grid(alignment: .leading, horizontalSpacing: 28, verticalSpacing: 18) {
                    GridRow {
                        figure("sun.max.fill", .yellow, day.solar, "Solar")
                        figure("house.fill", .white, day.home, "Home")
                    }
                    GridRow {
                        figure("arrow.down", .cyan, day.gridIn, "From grid")
                        figure("arrow.up", .mint, day.gridOut, "To grid")
                    }
                }
            } else {
                Text("Reading…").font(.system(size: 24)).opacity(0.6)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(26)
        .task {
            while !Task.isCancelled {
                if let api = model.api, let fresh = try? await api.energy() { day = fresh }
                try? await Task.sleep(for: .seconds(300))
            }
        }
    }

    private func figure(_ symbol: String, _ color: Color, _ value: Double, _ name: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 38)
            VStack(alignment: .leading, spacing: 0) {
                Text("\(Format.number(value)) kWh")
                    .font(.system(size: 34, weight: .semibold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(name).font(.system(size: 22)).opacity(0.75)
            }
        }
    }
}

struct ListTile: View {
    @Environment(AppModel.self) private var model
    let entityID: String?
    let title: String
    @State private var items: [ListItem] = []

    var body: some View {
        let open = items.filter { !$0.done }
        VStack(alignment: .leading, spacing: 10) {
            Label {
                VStack(alignment: .leading, spacing: 0) {
                    Text(title).font(.system(size: 28, weight: .bold)).lineLimit(1)
                    Text(open.isEmpty ? "All done" : "\(open.count) to get").font(.system(size: 22)).opacity(0.75)
                }
            } icon: {
                Image(systemName: "checklist").font(.system(size: 30, weight: .semibold))
            }
            ForEach(open.prefix(5)) { item in
                Label(item.title, systemImage: "circle")
                    .font(.system(size: 26, weight: .medium))
                    .lineLimit(1)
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
                .font(.system(size: 28, weight: .bold))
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

/// A fresh picture every few seconds.
struct CameraTile: View {
    @Environment(AppModel.self) private var model
    let entityID: String?
    let title: String

    var body: some View {
        TimelineView(.periodic(from: .now, by: 5)) { moment in
            ZStack(alignment: .bottomLeading) {
                Color.black
                if let api = model.api, let entityID {
                    AsyncImage(url: api.cameraStill(entityID, tick: Int(moment.date.timeIntervalSince1970 / 5))) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        Color.black
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                }
                Text(title)
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(.black.opacity(0.5), in: Capsule())
                    .padding(16)
            }
        }
    }
}

/// Raise or lower a thermostat's target, a degree at a time.
struct ClimateSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let entityID: String
    let title: String

    var body: some View {
        let entity = model.home.entity(entityID)
        let target = entity?.attributes["temperature"]?.double
        VStack(spacing: 44) {
            Text(title).font(.title2.weight(.bold))
            HStack(spacing: 60) {
                Button { change(by: -1) } label: { Image(systemName: "minus").font(.system(size: 44, weight: .bold)) }
                Text(target.map { "\(Int($0.rounded()))°" } ?? "--")
                    .font(.system(size: 180, weight: .medium, design: .rounded))
                    .monospacedDigit()
                Button { change(by: 1) } label: { Image(systemName: "plus").font(.system(size: 44, weight: .bold)) }
            }
            .disabled(target == nil)
            if let inside = entity?.attributes["current_temperature"]?.double {
                Text("\(Int(inside.rounded()))° inside").font(.title3).foregroundStyle(.secondary)
            }
            Button("Done") { dismiss() }
        }
    }

    private func change(by step: Double) {
        model.touch()
        guard let target = model.home.entity(entityID)?.attributes["temperature"]?.double else { return }
        model.home.call(entityID, "set_temperature", data: ["temperature": target + step])
    }
}

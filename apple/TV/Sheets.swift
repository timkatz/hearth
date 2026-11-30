import SwiftUI

/// A camera, as large as the screen, refreshed every second.
struct CameraSheet: View {
    @Environment(\.dismiss) private var dismiss
    let entityID: String
    let title: String

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            CameraPicture(entityID: entityID, every: 1, fill: false)
                .ignoresSafeArea()
            Text(title)
                .font(.system(size: 30, weight: .semibold))
                .padding(.horizontal, 22)
                .padding(.vertical, 10)
                .background(.black.opacity(0.55), in: Capsule())
                .padding(50)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
        .focusable()
        .focusEffectDisabled()
        .onTapGesture { dismiss() }
    }
}

/// A tile's card: every control it has, and its readings. Opened by holding the tile, or by
/// pressing one that has nothing to switch.
struct DetailSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let widget: Widget
    let layout: BoardLayout

    @State private var items: [ListItem] = []
    @State private var events: [CalendarEvent] = []
    @State private var day: EnergyDay?
    @State private var asking = false
    @State private var removing = false

    private var entity: Entity? { model.home.entity(widget.type == "weather" ? (widget.entity ?? layout.context.weather) : widget.entity) }
    private var title: String { widget.name ?? entity?.name ?? "" }

    var body: some View {
        VStack(alignment: .leading, spacing: 30) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.system(size: 54, weight: .bold))
                if let entity, !["energy", "list", "calendar", "weather", "clock"].contains(widget.type) {
                    Text(Format.condition(entity.state)).font(.system(size: 30)).foregroundStyle(.secondary)
                }
            }
            controls
            HStack(spacing: 22) {
                Button("Done") { dismiss() }
                Spacer()
                // The tile itself: where it sits, how big it is, whether it stays.
                Button {
                    dismiss()
                    model.movingTile = widget.id
                } label: {
                    Label("Move", systemImage: "arrow.up.and.down.and.arrow.left.and.right")
                }
                Button {
                    resize()
                } label: {
                    Label(sizeName, systemImage: "arrow.up.left.and.arrow.down.right")
                }
                Button(role: .destructive) {
                    removing = true
                } label: {
                    Label("Remove", systemImage: "trash")
                }
            }
        }
        .frame(maxWidth: 1100, alignment: .leading)
        .padding(80)
        .task { await load() }
        .alert("Remove \(title.isEmpty ? "this tile" : title) from the home screen?", isPresented: $removing) {
            Button("Remove", role: .destructive) {
                let id = widget.id
                model.editWidgets { list in list.removeAll { ($0["id"] as? String) == id } }
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        }
        .alert(widget.type == "lock" ? "Unlock \(title)?" : "Open \(title)?", isPresented: $asking) {
            Button(widget.type == "lock" ? "Unlock" : "Open", role: .destructive) { call(widget.type == "lock" ? "unlock" : "open_cover") }
            Button("Cancel", role: .cancel) {}
        }
    }

    /// Sizes a tile can take, in the order the Size button steps through them.
    private static let sizes: [(w: Int, h: Int, name: String)] = [(1, 1, "Small"), (2, 1, "Wide"), (1, 2, "Tall"), (2, 2, "Large")]

    /// The tile as the layout has it now, which changes as it is resized.
    private var live: Widget { model.layout?.faces.first?.widgets.first { $0.id == widget.id } ?? widget }
    private var sizeName: String { Self.sizes.first { $0.w == live.w && $0.h == live.h }?.name ?? "\(live.w)×\(live.h)" }

    private func resize() {
        model.touch()
        let index = Self.sizes.firstIndex { $0.w == live.w && $0.h == live.h } ?? -1
        let next = Self.sizes[(index + 1) % Self.sizes.count]
        let id = widget.id
        model.editWidgets { list in
            if let i = list.firstIndex(where: { ($0["id"] as? String) == id }) {
                list[i]["w"] = next.w
                list[i]["h"] = next.h
            }
        }
    }

    private func call(_ service: String, _ data: [String: Any] = [:]) {
        model.touch()
        if let id = entity?.id { model.home.call(id, service, data: data) }
    }

    private func load() async {
        guard let api = model.api else { return }
        switch widget.type {
        case "list": if let id = widget.entity { items = (try? await api.list(id)) ?? [] }
        case "calendar": if let id = widget.entity { events = (try? await api.events(id)) ?? [] }
        case "energy": day = try? await api.energy()
        default: break
        }
    }

    @ViewBuilder
    private var controls: some View {
        switch widget.type {
        case "light":
            row {
                Button(entity?.state == "on" ? "Turn off" : "Turn on") { call("toggle") }
                ForEach([25, 50, 75, 100], id: \.self) { percent in
                    Button("\(percent)%") { call("turn_on", ["brightness_pct": percent]) }
                }
            }
        case "fan":
            row {
                Button(entity?.state == "on" ? "Turn off" : "Turn on") { call("toggle") }
                ForEach([20, 40, 60, 80, 100], id: \.self) { percent in
                    Button("\(percent)%") { call("set_percentage", ["percentage": percent]) }
                }
            }
            if let modes = entity?.attributes["preset_modes"]?.array?.compactMap(\.string), !modes.isEmpty {
                labelled("Mode") {
                    ForEach(modes, id: \.self) { mode in
                        Button(Format.condition(mode) + (entity?.attributes["preset_mode"]?.string == mode ? " ✓" : "")) { call("set_preset_mode", ["preset_mode": mode]) }
                    }
                }
            }
            if case .bool(let turning)? = entity?.attributes["oscillating"] {
                labelled("Rotation") {
                    Button(turning ? "Rotating ✓" : "Rotating") { call("oscillate", ["oscillating": true]) }
                    Button(turning ? "Still" : "Still ✓") { call("oscillate", ["oscillating": false]) }
                }
            }
        case "remote":
            RemotePad(asleep: entity?.state != "on") { command in call("send_command", ["command": command]) }
        case "climate":
            let target = entity?.attributes["temperature"]?.double
            HStack(spacing: 50) {
                Button { if let target { call("set_temperature", ["temperature": target - 1]) } } label: { Image(systemName: "minus").font(.system(size: 40, weight: .bold)) }
                Text(target.map { "\(Int($0.rounded()))°" } ?? "--")
                    .font(.system(size: 170, weight: .medium, design: .rounded))
                    .monospacedDigit()
                Button { if let target { call("set_temperature", ["temperature": target + 1]) } } label: { Image(systemName: "plus").font(.system(size: 40, weight: .bold)) }
            }
            if let modes = entity?.attributes["hvac_modes"]?.array?.compactMap(\.string) {
                labelled("Mode") {
                    ForEach(modes, id: \.self) { mode in
                        Button(Format.condition(mode) + (entity?.state == mode ? " ✓" : "")) { call("set_hvac_mode", ["hvac_mode": mode]) }
                    }
                }
            }
            if let inside = entity?.attributes["current_temperature"]?.double {
                Text("\(Int(inside.rounded()))° inside").font(.system(size: 30)).foregroundStyle(.secondary)
            }
        case "lock":
            row {
                Button("Lock") { call("lock") }
                Button("Unlock…") { asking = true }
            }
        case "cover":
            row {
                Button("Close") { call("close_cover") }
                Button("Open…") { asking = true }
            }
        case "media":
            row {
                Button { call("media_previous_track") } label: { Image(systemName: "backward.fill") }
                Button { call("media_play_pause") } label: { Image(systemName: entity?.state == "playing" ? "pause.fill" : "play.fill") }
                Button { call("media_next_track") } label: { Image(systemName: "forward.fill") }
                Button { call("volume_down") } label: { Image(systemName: "speaker.minus.fill") }
                Button { call("volume_up") } label: { Image(systemName: "speaker.plus.fill") }
            }
            if let song = entity?.attributes["media_title"]?.string {
                Text(song).font(.system(size: 30)).foregroundStyle(.secondary)
            }
        case "vacuum":
            row {
                Button("Start") { call("start") }
                Button("Pause") { call("pause") }
                Button("Send home") { call("return_to_base") }
            }
        case "scene":
            row { Button("Run this scene") { call("turn_on") } }
        case "list":
            VStack(alignment: .leading, spacing: 14) {
                ForEach(items.filter { !$0.done } + items.filter(\.done)) { item in
                    Label(item.title, systemImage: item.done ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 32, weight: .medium))
                        .opacity(item.done ? 0.55 : 1)
                }
                if items.isEmpty { Text("Nothing on this list").font(.system(size: 30)).foregroundStyle(.secondary) }
            }
        case "calendar":
            VStack(alignment: .leading, spacing: 14) {
                ForEach(Array(events.prefix(8).enumerated()), id: \.offset) { _, event in
                    HStack {
                        Text(event.title).font(.system(size: 32, weight: .semibold))
                        Spacer(minLength: 30)
                        Text(Format.when(event)).font(.system(size: 30)).foregroundStyle(.secondary)
                    }
                }
                if events.isEmpty { Text("Nothing coming up").font(.system(size: 30)).foregroundStyle(.secondary) }
            }
        case "energy":
            if let day {
                Grid(alignment: .leading, horizontalSpacing: 70, verticalSpacing: 22) {
                    GridRow { reading("Solar made", day.solar); reading("Home used", day.home) }
                    GridRow { reading("From the grid", day.gridIn); reading("To the grid", day.gridOut) }
                    GridRow { reading("Into the battery", day.batteryIn); reading("From the battery", day.batteryOut) }
                }
            }
        case "weather":
            if let entity {
                HStack(spacing: 24) {
                    Image(systemName: Format.weatherSymbol(entity.state)).symbolRenderingMode(.multicolor).font(.system(size: 90))
                    Text(Format.degrees(entity.attributes["temperature"])).font(.system(size: 130, weight: .semibold, design: .rounded))
                    Text(Format.condition(entity.state)).font(.system(size: 36)).foregroundStyle(.secondary)
                }
                HStack(spacing: 44) {
                    ForEach(Array((entity.attributes["forecast"]?.array ?? []).prefix(6).enumerated()), id: \.offset) { index, forecast in
                        VStack(spacing: 8) {
                            Text(index == 0 ? "Today" : dayName(forecast["date"]?.string)).font(.system(size: 26, weight: .semibold)).foregroundStyle(.secondary)
                            Image(systemName: Format.weatherSymbol(forecast["condition"]?.string ?? "")).symbolRenderingMode(.multicolor).font(.system(size: 40))
                            Text(Format.degrees(forecast["high"])).font(.system(size: 30, weight: .semibold))
                            Text(Format.degrees(forecast["low"])).font(.system(size: 28)).foregroundStyle(.secondary)
                        }
                    }
                }
            }
        default:
            EmptyView()
        }
    }

    private func row<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        HStack(spacing: 22) { content() }
    }

    private func labelled<Content: View>(_ name: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(name).font(.system(size: 26, weight: .semibold)).foregroundStyle(.secondary)
            HStack(spacing: 22) { content() }
        }
    }

    private func reading(_ name: String, _ value: Double) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(name).font(.system(size: 26)).foregroundStyle(.secondary)
            Text("\(Format.number(value)) kWh").font(.system(size: 48, weight: .semibold, design: .rounded))
        }
    }

    private func dayName(_ date: String?) -> String {
        guard let date, let parsed = try? Date(date + "T12:00:00Z", strategy: .iso8601) else { return "" }
        return parsed.formatted(.dateTime.weekday(.abbreviated))
    }
}

/// The remote for another television. "Take control" opens a pad that fills the screen and
/// is the only thing on it, so every arrow, Select and Play/Pause goes through to the other
/// television; Back gives the remote back. The buttons beneath do the rest.
struct RemotePad: View {
    let asleep: Bool
    let send: (String) -> Void
    @State private var engaged = false

    var body: some View {
        VStack(alignment: .leading, spacing: 26) {
            Button {
                engaged = true
            } label: {
                Label("Take control", systemImage: "hand.tap.fill")
                    .font(.system(size: 32, weight: .semibold))
                    .frame(width: 720, height: 150)
            }
            HStack(spacing: 20) {
                Button { send("menu") } label: { Label("Back", systemImage: "chevron.backward") }
                Button { send("home") } label: { Label("TV", systemImage: "tv") }
                Button { send("play_pause") } label: { Label("Play/Pause", systemImage: "playpause.fill") }
                Button { send("volume_down") } label: { Image(systemName: "speaker.minus.fill") }
                Button { send("volume_up") } label: { Image(systemName: "speaker.plus.fill") }
                Button { send(asleep ? "wakeup" : "suspend") } label: { Label(asleep ? "Wake" : "Sleep", systemImage: "power") }
            }
        }
        .fullScreenCover(isPresented: $engaged) {
            RemoteSurface(send: send)
        }
    }
}

/// The pad itself: one surface holding the focus, passing what the remote does straight on.
private struct RemoteSurface: View {
    let send: (String) -> Void
    @FocusState private var focused: Bool
    @State private var last: String?

    var body: some View {
        ZStack {
            Color.black.opacity(0.82).ignoresSafeArea()
            VStack(spacing: 40) {
                ZStack {
                    RoundedRectangle(cornerRadius: 60, style: .continuous).fill(.white.opacity(0.1))
                    RoundedRectangle(cornerRadius: 60, style: .continuous).strokeBorder(.white.opacity(0.35), lineWidth: 2)
                    arrow("chevron.up", "up").offset(y: -190)
                    arrow("chevron.down", "down").offset(y: 190)
                    arrow("chevron.left", "left").offset(x: -400)
                    arrow("chevron.right", "right").offset(x: 400)
                    Circle().fill(.white.opacity(last == "select" ? 0.9 : 0.06)).overlay(Circle().strokeBorder(.white.opacity(0.45), lineWidth: 2)).frame(width: 130, height: 130)
                    if let last, !["up", "down", "left", "right", "select"].contains(last) {
                        Text(last == "menu" ? "Back" : "Play/Pause").font(.system(size: 30, weight: .bold)).offset(y: 110)
                    }
                }
                .frame(width: 960, height: 520)
                Text("Swipe and press as on its own remote  ·  Hold for Back  ·  Play/Pause works  ·  Back returns to Hearth")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .focusable()
        .focused($focused)
        .focusEffectDisabled()
        .onAppear { focused = true }
        .onTapGesture { press("select") }
        .onLongPressGesture(minimumDuration: 0.5) { press("menu") }
        .onMoveCommand { direction in
            switch direction {
            case .up: press("up")
            case .down: press("down")
            case .left: press("left")
            case .right: press("right")
            @unknown default: break
            }
        }
        .onPlayPauseCommand { press("play_pause") }
        .presentationBackground(.clear)
    }

    private func arrow(_ symbol: String, _ command: String) -> some View {
        Image(systemName: symbol).font(.system(size: 54, weight: .bold)).foregroundStyle(.white.opacity(last == command ? 1 : 0.3))
    }

    private func press(_ command: String) {
        send(command)
        last = command
        Task {
            try? await Task.sleep(for: .milliseconds(260))
            if last == command { last = nil }
        }
    }
}

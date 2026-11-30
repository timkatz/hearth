import SwiftUI

/// What is open over the home.
enum Panel: Identifiable {
    case detail(Widget)
    case camera(id: String, title: String)
    case settings

    var id: String {
        switch self {
        case .detail(let widget): return "detail-" + widget.id
        case .camera(let id, _): return "camera-" + id
        case .settings: return "settings"
        }
    }
}

/// The places along the bar at the top of the screen.
enum BarItem: String, CaseIterable {
    case home, cameras, standby, settings

    var title: String {
        switch self {
        case .home: return "Home"
        case .cameras: return "Cameras"
        case .standby: return "Standby"
        case .settings: return "Settings"
        }
    }

    var symbol: String {
        switch self {
        case .home: return "house.fill"
        case .cameras: return "video.fill"
        case .standby: return "moon.stars.fill"
        case .settings: return "gearshape.fill"
        }
    }

    var key: String { "bar:" + rawValue }
}

/// The app's main screen: a bar across the top, and under it the home's tiles or its cameras.
///
/// The whole screen is one focusable surface that keeps its own cursor. Apple's focus search
/// can leave tiles in a grid of mixed sizes unreachable; moving by the grid's own geometry
/// can't. The bar is part of the same cursor, so up from the top row always reaches it.
struct HomeView: View {
    @Environment(AppModel.self) private var model
    let layout: BoardLayout
    let face: Face

    @State private var showingCameras = false
    @State private var cursor = ""
    /// Where the cursor was in the content, to go back to when leaving the bar.
    @State private var lastInContent = ""
    @State private var panel: Panel?
    @State private var asking: Widget?
    @State private var cameras: [NamedEntity] = []
    @FocusState private var hasFocus: Bool

    private static let cameraColumns = 3

    var body: some View {
        let tint = Tint.named(face.tint)
        let columns = max(1, face.columns)
        let packed = packTiles(face.widgets, columns: columns)
        let rows = max(max(1, face.rows), packed.rows)
        let cameraPlaces = cameras.indices.map { GridPlace(column: $0 % Self.cameraColumns, row: $0 / Self.cameraColumns, width: 1, height: 1) }
        let places = showingCameras ? cameraPlaces : packed.places
        ZStack(alignment: .top) {
            Wallpaper(tint: tint, pattern: face.pattern).ignoresSafeArea()
            Group {
                if showingCameras {
                    cameraGrid(places: cameraPlaces, tint: tint)
                        .transition(.opacity)
                } else {
                    TileGrid(columns: columns, rows: rows, places: packed.places, spacing: 32) {
                        ForEach(face.widgets) { widget in
                            TileView(widget: widget, layout: layout, tint: tint, glass: Glass.named(face.glass), focused: hasFocus && cursor == widget.id)
                                .overlay(alignment: .top) {
                                    if model.movingTile == widget.id {
                                        Label("Moving", systemImage: "arrow.up.and.down.and.arrow.left.and.right")
                                            .font(.system(size: 22, weight: .bold))
                                            .foregroundStyle(.black)
                                            .padding(.horizontal, 16)
                                            .padding(.vertical, 8)
                                            .background(.white, in: Capsule())
                                            .offset(y: -18)
                                    }
                                }
                                .zIndex(cursor == widget.id ? 1 : 0)
                        }
                    }
                    .transition(.opacity)
                }
            }
            .padding(.horizontal, 72)
            .padding(.top, 122)
            .padding(.bottom, 56)

            bar

            Text(model.movingTile != nil ? "Move it with the arrows · Press to set it down" : "Press to switch or open · Hold, or Play/Pause, for a tile's controls")
                .font(.system(size: 21, weight: .semibold))
                .foregroundStyle(.white.opacity(model.movingTile != nil ? 0.95 : 0.5))
                .frame(maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, 14)
        }
        .animation(.easeInOut(duration: 0.3), value: showingCameras)
        .onChange(of: model.movingTile) { _, moving in
            if let moving { cursor = moving }
        }
        .ignoresSafeArea()
        .focusable()
        .focused($hasFocus)
        .focusEffectDisabled()
        .onMoveCommand { direction in
            model.touch()
            move(direction, places: places)
        }
        .onTapGesture { press() }
        .onLongPressGesture(minimumDuration: 0.5) { hold() }
        // Play/Pause opens the card of the tile you are on, the same as holding it. With
        // nothing to open (on the bar), it plays or pauses the music.
        .onPlayPauseCommand {
            model.touch()
            if current != nil, model.movingTile == nil {
                hold()
            } else if let player = layout.context.media {
                model.home.call(player, "media_play_pause")
            }
        }
        // Back from the cameras goes home rather than out of the app.
        .onExitCommand(perform: showingCameras ? { show(cameras: false) } : nil)
        .onAppear {
            if contentKeys.isEmpty || !contentKeys.contains(cursor) { cursor = contentKeys.first ?? BarItem.home.key }
            hasFocus = true
        }
        .task {
            if let api = model.api, let found = try? await api.cameras() { cameras = found.sorted { $0.name < $1.name } }
        }
        // A camera takes the whole screen; everything else is a sheet.
        .fullScreenCover(item: cameraPanel) { panel in
            if case .camera(let id, let title) = panel { CameraSheet(entityID: id, title: title) }
        }
        .fullScreenCover(isPresented: showingSettings) { SettingsView() }
        .sheet(item: sheetPanel) { panel in
            switch panel {
            case .detail(let widget): DetailSheet(widget: widget, layout: layout)
            case .camera: EmptyView() // shown full screen, below
            case .settings: EmptyView() // shown full screen, below
            }
        }
        .alert(askingTitle, isPresented: isAsking) {
            Button(asking?.type == "lock" ? "Unlock" : "Open", role: .destructive) {
                if let widget = asking, let id = widget.entity { model.home.call(id, widget.type == "lock" ? "unlock" : "open_cover") }
                asking = nil
            }
            Button("Cancel", role: .cancel) { asking = nil }
        }
    }

    private func cameraGrid(places: [GridPlace], tint: Tint) -> some View {
        let rows = max(2, (cameras.count + Self.cameraColumns - 1) / Self.cameraColumns)
        return TileGrid(columns: Self.cameraColumns, rows: rows, places: places, spacing: 28) {
            ForEach(cameras) { camera in
                let key = "cam:" + camera.id
                TileChrome(lit: false, ink: tint.ink, glass: Glass.named(face.glass), focused: hasFocus && cursor == key) {
                    CameraTile(entityID: camera.id, title: camera.name.replacingOccurrences(of: " Live view", with: ""))
                }
                .zIndex(cursor == key ? 1 : 0)
            }
        }
        .overlay {
            if cameras.isEmpty { Text("No cameras found").font(.system(size: 34, weight: .semibold)).opacity(0.7) }
        }
    }

    private var cameraPanel: Binding<Panel?> {
        Binding(
            get: {
                if case .camera = panel { return panel }
                return nil
            },
            set: { if $0 == nil { panel = nil } }
        )
    }

    private var showingSettings: Binding<Bool> {
        Binding(
            get: {
                if case .settings = panel { return true }
                return false
            },
            set: { if !$0 { panel = nil } }
        )
    }

    private var sheetPanel: Binding<Panel?> {
        Binding(
            get: {
                if case .detail = panel { return panel }
                return nil
            },
            set: { if $0 == nil { panel = nil } }
        )
    }

    private var askingTitle: String {
        asking?.type == "lock" ? "Unlock \(name(asking))?" : "Open \(name(asking))?"
    }

    private var isAsking: Binding<Bool> {
        Binding(get: { asking != nil }, set: { if !$0 { asking = nil } })
    }

    /// The bar: where you are, and the way to the cameras, standby and settings.
    private var bar: some View {
        HStack(spacing: 6) {
            ForEach(BarItem.allCases, id: \.self) { item in
                let here = hasFocus && cursor == item.key
                let current = (item == .home && !showingCameras) || (item == .cameras && showingCameras)
                HStack(spacing: 10) {
                    Image(systemName: item.symbol).font(.system(size: 22, weight: .semibold))
                    Text(item.title).font(.system(size: 25, weight: .semibold))
                }
                .padding(.horizontal, 26)
                .frame(height: 58)
                .foregroundStyle(here ? Color.black : Color.white.opacity(current ? 1 : 0.72))
                .background {
                    Capsule().fill(here ? AnyShapeStyle(.white) : AnyShapeStyle(.white.opacity(current ? 0.22 : 0)))
                }
                .scaleEffect(here ? 1.08 : 1)
                .shadow(color: .black.opacity(here ? 0.35 : 0), radius: 18, y: 10)
                .animation(.spring(duration: 0.28, bounce: 0.2), value: here)
            }
        }
        .padding(7)
        .background {
            Capsule().fill(Color(red: 0.05, green: 0.05, blue: 0.12).opacity(0.38))
            Capsule().strokeBorder(.white.opacity(0.18), lineWidth: 1)
        }
        .padding(.top, 30)
    }

    private func name(_ widget: Widget?) -> String {
        widget?.name ?? model.home.entity(widget?.entity)?.name ?? "it"
    }

    /// What the cursor can rest on under the bar, in the order the grid holds it.
    private var contentKeys: [String] {
        showingCameras ? cameras.map { "cam:" + $0.id } : face.widgets.map(\.id)
    }

    private var current: Widget? { face.widgets.first { $0.id == cursor } }

    private func show(cameras wanted: Bool) {
        guard showingCameras != wanted else { return }
        showingCameras = wanted
        lastInContent = ""
        if !cursor.hasPrefix("bar:") { cursor = contentKeys.first ?? BarItem.home.key }
    }

    // MARK: Moving

    private func move(_ direction: MoveCommandDirection, places: [GridPlace]) {
        let way: MoveDirection
        switch direction {
        case .up: way = .up
        case .down: way = .down
        case .left: way = .left
        case .right: way = .right
        @unknown default: return
        }
        let keys = contentKeys
        if let moving = model.movingTile, !showingCameras {
            // Carrying a tile: it takes the place of the tile in that direction.
            guard let from = face.widgets.firstIndex(where: { $0.id == moving }), from < places.count,
                  let to = nextTile(from: places[from], toward: way, among: places) else { return }
            cursor = moving
            model.editWidgets { list in
                guard let index = list.firstIndex(where: { ($0["id"] as? String) == moving }), list.indices.contains(to) else { return }
                let tile = list.remove(at: index)
                list.insert(tile, at: min(to, list.count))
            }
            return
        }
        if cursor.hasPrefix("bar:") {
            let items = BarItem.allCases
            guard let index = items.firstIndex(where: { $0.key == cursor }) else { return }
            switch way {
            case .left: if index > 0 { cursor = items[index - 1].key }
            case .right: if index < items.count - 1 { cursor = items[index + 1].key }
            case .down:
                if keys.contains(lastInContent) { cursor = lastInContent } else if let first = keys.first { cursor = first }
            case .up: break
            }
            return
        }
        guard let index = keys.firstIndex(of: cursor), index < places.count else {
            cursor = keys.first ?? BarItem.home.key
            return
        }
        if let next = nextTile(from: places[index], toward: way, among: places), next < keys.count {
            cursor = keys[next]
        } else if way == .up {
            // Nothing above the top row but the bar.
            lastInContent = cursor
            cursor = (showingCameras ? BarItem.cameras : BarItem.home).key
        }
    }

    // MARK: Pressing

    /// A press does the obvious thing. Opening a door or unlocking asks first.
    private func press() {
        model.touch()
        if model.movingTile != nil {
            model.movingTile = nil // set down where it is
            return
        }
        if let item = BarItem.allCases.first(where: { $0.key == cursor }) {
            switch item {
            case .home: show(cameras: false)
            case .cameras: show(cameras: true)
            case .standby: model.startStandby()
            case .settings: panel = .settings
            }
            return
        }
        if cursor.hasPrefix("cam:"), let camera = cameras.first(where: { "cam:" + $0.id == cursor }) {
            panel = .camera(id: camera.id, title: camera.name.replacingOccurrences(of: " Live view", with: ""))
            return
        }
        guard let widget = current else { return }
        let entity = model.home.entity(widget.entity)
        switch widget.type {
        case "light", "fan":
            if let entity { model.home.call(entity.id, "toggle") }
        case "scene":
            if let entity { model.home.call(entity.id, "turn_on") }
        case "media":
            if let entity { model.home.call(entity.id, "media_play_pause") }
        case "vacuum":
            if let entity { model.home.call(entity.id, entity.state == "cleaning" ? "return_to_base" : "start") }
        case "lock":
            guard let entity else { return }
            if entity.state == "locked" { asking = widget } else { model.home.call(entity.id, "lock") }
        case "cover":
            guard let entity else { return }
            if entity.state == "closed" { asking = widget } else { model.home.call(entity.id, "close_cover") }
        case "camera":
            if let id = widget.entity { panel = .camera(id: id, title: name(widget)) }
        case "clock":
            model.startStandby() // the clock leads to the standby clock
        default:
            panel = .detail(widget)
        }
    }

    /// Holding opens the tile's card: every control it has, and its readings.
    private func hold() {
        model.touch()
        if model.movingTile != nil { return }
        if cursor.hasPrefix("bar:") || cursor.hasPrefix("cam:") {
            press()
        } else if let widget = current {
            if widget.type == "camera", let id = widget.entity { panel = .camera(id: id, title: name(widget)) } else { panel = .detail(widget) }
        }
    }
}

/// How the tiles' glass looks, as chosen in Hearth's Settings.
struct Glass {
    let top: Double
    let middle: Double
    let bottom: Double
    let dark: Bool

    static func named(_ name: String) -> Glass {
        switch name {
        case "clear": return Glass(top: 0.16, middle: 0.03, bottom: 0.08, dark: false)
        case "frosted": return Glass(top: 0.36, middle: 0.2, bottom: 0.26, dark: false)
        case "dark": return Glass(top: 0.5, middle: 0.56, bottom: 0.62, dark: true)
        default: return Glass(top: 0.3, middle: 0.08, bottom: 0.16, dark: false)
        }
    }
}

/// A pane of glass that lifts and brightens when the remote is on it.
struct TileChrome<Label: View>: View {
    let lit: Bool
    let ink: Color
    let glass: Glass
    /// No pane behind it: the analog clock is its own round piece of glass.
    var bare = false
    let focused: Bool
    @ViewBuilder let label: Label

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 38, style: .continuous)
        let lift = focused ? 0.12 : 0
        label
            // Exactly the cell it was given: content too large for it is cut at the glass's edge,
            // never allowed to push the tile past its neighbours or off the screen.
            .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
            .foregroundStyle(lit ? ink : .white)
            .background {
                if lit {
                    shape.fill(LinearGradient(colors: [.white, Color(hex: 0xECECF2)], startPoint: .top, endPoint: .bottom))
                } else if !bare || focused {
                    let base: Color = glass.dark ? Color(red: 0.06, green: 0.06, blue: 0.13) : .white
                    shape.fill(LinearGradient(
                        stops: [
                            .init(color: base.opacity(glass.top + lift), location: 0),
                            .init(color: base.opacity(glass.middle + lift), location: 0.42),
                            .init(color: base.opacity(glass.middle + lift), location: 0.62),
                            .init(color: base.opacity(glass.bottom + lift), location: 1),
                        ],
                        startPoint: .topLeading, endPoint: .bottomTrailing))
                    // the glow just inside the edge that gives the glass its thickness
                    shape.strokeBorder(.white.opacity(0.1), lineWidth: 14).blur(radius: 12).clipShape(shape)
                }
            }
            .clipShape(shape)
            .overlay {
                if !bare || focused || lit {
                    shape.strokeBorder(
                        LinearGradient(
                            stops: [
                                .init(color: .white.opacity(focused ? 1 : 0.95), location: 0),
                                .init(color: .white.opacity(focused ? 0.85 : 0.28), location: 0.22),
                                .init(color: .white.opacity(focused ? 0.7 : 0.08), location: 0.5),
                                .init(color: .white.opacity(focused ? 0.8 : 0.2), location: 0.78),
                                .init(color: .white.opacity(focused ? 1 : 0.7), location: 1),
                            ],
                            startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: focused ? 4 : 1.5)
                }
            }
            .shadow(color: Color(red: 0, green: 0, blue: 0.12).opacity(focused ? 0.5 : 0.2), radius: focused ? 36 : 16, y: focused ? 24 : 10)
            .scaleEffect(focused ? 1.07 : 1)
            .animation(.spring(duration: 0.3, bounce: 0.25), value: focused)
    }
}

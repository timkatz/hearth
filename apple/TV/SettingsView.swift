import SwiftUI

/// Everything that can be changed from the couch: the wallpaper, the glass, the grid, the
/// tiles, standby, and which server this TV talks to. Changes are saved to the server, so
/// every screen showing this home follows.
struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    static let tints = ["periwinkle", "indigo", "sky", "teal", "forest", "amber", "coral", "rose", "plum", "sand", "graphite", "midnight"]
    static let patterns: [(id: String, name: String)] = [
        ("silk", "Silk"), ("aurora", "Aurora"), ("folds", "Folds"), ("waves", "Strands"), ("contours", "Contours"), ("orbs", "Orbs"),
        ("dusk", "Dusk"), ("prism", "Prism"), ("mesh", "Mesh"), ("glow", "Glow"), ("dots", "Dots"), ("carbon", "Carbon"), ("plain", "Plain"),
    ]

    var body: some View {
        NavigationStack {
            List {
                if !model.inDemo {
                    Section("Profile") {
                        NavigationLink {
                            ProfileScreen()
                        } label: {
                            let people = model.people
                            let who = people?.people.first { $0.id == model.person }?.name ?? "Everyone"
                            let place = people?.places.first { $0.id == model.place }?.name
                            LabeledContent("Who and where", value: place.map { "\(who) · \($0)" } ?? who)
                        }
                    }
                }
                if let face = model.layout?.faces.first {
                    Section("Wallpaper") {
                        NavigationLink {
                            WallpaperPicker()
                        } label: {
                            LabeledContent("Color and pattern", value: "\(face.tint.capitalized) · \(Self.patterns.first { $0.id == face.pattern }?.name ?? face.pattern.capitalized)")
                        }
                        Choice("Glass", selection: faceValue(face.glass, "glass"), options: [("clear", "Clear")] + [("standard", "Standard")] + [("frosted", "Frosted")] + [("dark", "Dark")])
                    }
                    Section("Home screen") {
                        NavigationLink("Tiles") { TilesEditor() }
                        Choice("Tiles across", selection: faceNumber(face.columns, "columns"), options: (4...8).map { ($0, "\($0)") })
                        Choice("Rows on screen", selection: faceNumber(face.rows, "rows"), options: (2...6).map { ($0, "\($0)") })
                        Choice("Clock", selection: Binding(get: { model.layout?.clock24 ?? false }, set: { value in model.edit { $0["clock24"] = value } }), options: [(false, "12-hour")] + [(true, "24-hour")])
                    }
                }
                Section("Standby") {
                    NavigationLink("Faces and options") { StandbyOptions() }
                    Button("Show standby now") {
                        dismiss()
                        model.startStandby()
                    }
                }
                Section("Weather") {
                    NavigationLink {
                        WeatherPlaceScreen()
                    } label: {
                        LabeledContent("Place", value: model.layout?.weather?.name ?? "Not chosen")
                    }
                    if let place = model.layout?.weather {
                        Choice("Temperatures in", selection: Binding(get: { place.unit ?? "F" }, set: { unit in
                            model.edit { layout in
                                var weather = layout["weather"] as? [String: Any] ?? [:]
                                weather["unit"] = unit
                                layout["weather"] = weather
                            }
                            Task { try? await Task.sleep(for: .seconds(1.5)); await model.home.refreshOwnWeather() }
                        }), options: [("F", "Fahrenheit"), ("C", "Celsius")])
                    }
                }
                Section(model.inDemo ? "Demo" : "Server") {
                    LabeledContent(model.inDemo ? "Showing the demo home" : (model.home.connected ? "Connected" : "Not connected"), value: model.inDemo ? "" : (model.api?.base.host ?? ""))
                    Button("Reload the layout") { Task { await model.refreshLayout() } }
                    Button(model.inDemo ? "Leave the demo" : "Use a different server", role: .destructive) {
                        dismiss()
                        model.forgetServer()
                    }
                }
            }
            .navigationTitle("Settings")
        }
        .presentationBackground { SettingsBackdrop() }
    }

    private func faceValue(_ current: String, _ key: String) -> Binding<String> {
        Binding(get: { current }, set: { value in model.editFace { $0[key] = value } })
    }

    private func faceNumber(_ current: Int, _ key: String) -> Binding<Int> {
        Binding(get: { current }, set: { value in model.editFace { $0[key] = value } })
    }
}

/// What sits behind Settings: dark and plain, so the lists read clearly.
struct SettingsBackdrop: View {
    var body: some View {
        LinearGradient(colors: [Color(hex: 0x1C1D26), Color(hex: 0x0B0B10)], startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()
    }
}

/// Color swatches and pattern thumbnails, each drawn as the wallpaper itself.
struct WallpaperPicker: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let face = model.layout?.faces.first
        ScrollView {
            VStack(alignment: .leading, spacing: 36) {
                Text("Color").font(.title3.weight(.semibold))
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(200), spacing: 36), count: 6), alignment: .leading, spacing: 36) {
                    ForEach(SettingsView.tints, id: \.self) { tint in
                        Button {
                            model.editFace { $0["tint"] = tint }
                        } label: {
                            WallpaperThumbnail(tint: .named(tint), width: 200)
                                .overlay(alignment: .bottomTrailing) { if face?.tint == tint { check } }
                        }
                        .buttonStyle(.card)
                    }
                }
                Text("Pattern").font(.title3.weight(.semibold)).padding(.top, 10)
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(300), spacing: 40), count: 5), alignment: .leading, spacing: 48) {
                    ForEach(SettingsView.patterns, id: \.id) { pattern in
                        Button {
                            model.editFace { $0["pattern"] = pattern.id }
                        } label: {
                            WallpaperThumbnail(tint: .named(face?.tint ?? "periwinkle"), pattern: pattern.id, width: 300)
                                .overlay(alignment: .bottomTrailing) { if face?.pattern == pattern.id { check } }
                                .overlay(alignment: .bottomLeading) {
                                    Text(pattern.name)
                                        .font(.system(size: 22, weight: .semibold))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(.black.opacity(0.4), in: Capsule())
                                        .padding(10)
                                }
                        }
                        .buttonStyle(.card)
                    }
                }
            }
            .padding(.horizontal, 80)
            .padding(.vertical, 50)
        }
        .navigationTitle("Wallpaper")
    }

    private var check: some View {
        Image(systemName: "checkmark.circle.fill")
            .font(.system(size: 34))
            .symbolRenderingMode(.palette)
            .foregroundStyle(.white, .blue)
            .padding(8)
    }
}

/// Standby: when it starts, which face it shows, and the Art face's paintings.
struct StandbyOptions: View {
    @Environment(AppModel.self) private var model
    @State private var collections: [ArtCollection] = []

    var body: some View {
        let standby = model.layout?.standby
        let face = StandbyFace.resolve(standby?.active)
        HStack(alignment: .top, spacing: 60) {
            // The face as it will look, live, changing as the choices are made.
            VStack(alignment: .leading, spacing: 22) {
                if let layout = model.layout {
                    FacePreview(face: face, layout: layout, width: 900)
                        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(.white.opacity(0.25), lineWidth: 2))
                        .shadow(color: .black.opacity(0.5), radius: 30, y: 16)
                }
                Text(face.title).font(.system(size: 44, weight: .bold))
                Text(face == .art ? "In standby, left and right turn through the paintings; up and down change the face. Hold to come back here." : "In standby, the arrows change the face. Hold to come back here.")
                    .font(.system(size: 26)).foregroundStyle(.secondary)
            }
            .frame(width: 900, alignment: .leading)
            .padding(.top, 20)
        List {
            NavigationLink {
                FaceGallery()
            } label: {
                LabeledContent("Face", value: face.title)
            }

            Choice("Starts after", selection: Binding(get: { standby?.idleSeconds ?? 0 }, set: { value in model.editStandby { $0["idleSeconds"] = value } }), options: [(0, "Never")] + [(30, "30 seconds")] + [(60, "1 minute")] + [(300, "5 minutes")] + [(900, "15 minutes")])
            // Playlists are made whatever face is showing; the Art face is where they hang.
            NavigationLink {
                PlaylistsScreen()
            } label: {
                LabeledContent("Playlists of paintings", value: (standby?.playlists.isEmpty ?? true) ? "Make one" : "\(standby?.playlists.count ?? 0)")
            }
            if face == .art {
            Section("Art face") {
                Choice("Paintings", selection: Binding(get: { standby?.artCollection ?? "vangogh" }, set: { value in
                    // the Art face's own choice, which is what it shows and what the web app sets
                    model.editStandby { standby in
                        var faces = standby["faces"] as? [String: Any] ?? [:]
                        var art = faces["art"] as? [String: Any] ?? [:]
                        art["art"] = value
                        faces["art"] = art
                        standby["faces"] = faces
                    }
                }), options: ((standby?.playlists ?? []).map { ArtCollection(id: "playlist:\($0.id)", name: $0.name) } + collections.filter { !$0.id.hasPrefix("playlist:") }).map { ($0.id, $0.name) })
                Choice("Picture", selection: artOption("size", standby?.faces["art"]?.options?["size"] ?? "large"), options: [("full-screen", "Full screen")] + [("full-framed", "Full screen, framed")] + [("large", "Hung on the wall, large")] + [("medium", "Hung, medium")] + [("small", "Hung, small")])
                Choice("Order", selection: artOption("order", standby?.faces["art"]?.options?["order"] ?? "in-order"), options: [("in-order", "In order"), ("shuffled", "Shuffled")])
                Choice("Paintings shown", selection: artOption("shapes", standby?.faces["art"]?.options?["shapes"] ?? "any"), options: [("any", "Any shape"), ("wide", "Wide ones only")])
                Choice("When framed to the screen", selection: artOption("fit", standby?.faces["art"]?.options?["fit"] ?? "balanced"), options: [("balanced", "Trimmed a little, for a more even mat"), ("whole", "The whole painting"), ("crop", "Fill the screen, cropped")])
                Choice("Frame", selection: artOption("frame", standby?.faces["art"]?.options?["frame"] ?? "none"), options: (["none", "black", "white", "oak", "walnut", "gold"]).map { ($0, $0.capitalized) })
                Choice("Mat", selection: artOption("mat", standby?.faces["art"]?.options?["mat"] ?? "none"), options: (["none", "thin", "narrow", "medium", "wide"]).map { ($0, $0.capitalized) })
                Choice("Mat color", selection: artOption("matcolor", standby?.faces["art"]?.options?["matcolor"] ?? "white"), options: (["white", "cream", "stone", "charcoal", "black"]).map { ($0, $0.capitalized) })
                Choice("Wall", selection: artOption("wall", standby?.faces["art"]?.options?["wall"] ?? "picture"), options: [("picture", "The picture, blurred")] + [("mat", "The mat, to the edges")] + (["dark", "light", "color", "black"]).map { ($0, $0.capitalized) })
                Choice("Label", selection: artOption("label", standby?.faces["art"]?.options?["label"] ?? "title-and-painter"), options: [("title-and-painter", "Always")] + [("briefly", "With each new painting, then fades")] + [("hidden", "Hidden")])
                Choice("Label size", selection: artOption("labelsize", standby?.faces["art"]?.options?["labelsize"] ?? "medium"), options: [("extra-small", "Extra small"), ("small", "Small"), ("medium", "Medium"), ("large", "Large"), ("extra-large", "Extra large")])
                Choice("Corner size", selection: artOption("cornersize", standby?.faces["art"]?.options?["cornersize"] ?? "medium"), options: [("extra-small", "Extra small"), ("small", "Small"), ("medium", "Medium"), ("large", "Large"), ("extra-large", "Extra large")])
                Choice("Label over the picture", selection: artOption("labelstyle", standby?.faces["art"]?.options?["labelstyle"] ?? "glass"), options: [("glass", "Dark glass"), ("light", "Light glass"), ("card", "Museum card"), ("plain", "Text only")])
                Choice("Corner", selection: artOption("corner", standby?.faces["art"]?.options?["corner"] ?? "clock"), options: [("clock", "Clock"), ("clock-and-date", "Clock and date"), ("clock-and-weather", "Clock and weather"), ("weather", "Weather"), ("next-event", "Next event"), ("nothing", "Nothing")])
                Choice("New painting every", selection: artOption("every", standby?.faces["art"]?.options?["every"] ?? "3-min"), options: [("1-min", "1 minute")] + [("3-min", "3 minutes")] + [("10-min", "10 minutes")] + [("1-hour", "1 hour")])
            }
            }
        }
        }
        .padding(.horizontal, 60)
        .navigationTitle("Standby")
        .task {
            if let api = model.api { collections = (try? await api.artCollections()) ?? [] }
        }
    }

    /// One of the Art face's own choices, kept where the web app keeps it.
    private func artOption(_ key: String, _ current: String) -> Binding<String> {
        Binding(get: { current }, set: { value in
            model.editStandby { standby in
                var faces = standby["faces"] as? [String: Any] ?? [:]
                var art = faces["art"] as? [String: Any] ?? [:]
                var options = art["options"] as? [String: Any] ?? [:]
                options[key] = value
                art["options"] = options
                faces["art"] = art
                standby["faces"] = faces
            }
        })
    }
}

/// The tiles on the home face: what each shows, its size and place, and adding or removing.
struct TilesEditor: View {
    @Environment(AppModel.self) private var model
    @State private var entities: [NamedEntity] = []

    static let kinds: [(type: String, name: String, domain: String?, w: Int, h: Int)] = [
        ("clock", "Clock", nil, 1, 1), ("light", "Light", "light", 1, 1), ("climate", "Thermostat", "climate", 2, 2), ("lock", "Lock", "lock", 1, 1),
        ("cover", "Garage or cover", "cover", 1, 1), ("fan", "Fan or purifier", "fan", 1, 1), ("vacuum", "Robot vacuum", "vacuum", 1, 1),
        ("energy", "Solar or power", "sensor", 2, 2), ("scene", "Scene", "scene", 1, 1), ("media", "Music", "media_player", 2, 1),
        ("calendar", "Upcoming events", "calendar", 2, 1), ("list", "Shared list", "todo", 1, 2), ("camera", "Camera", "camera", 2, 1), ("weather", "Weather", "weather", 2, 1),
    ]

    var body: some View {
        let widgets = model.layout?.faces.first?.widgets ?? []
        List {
            Section {
                ForEach(Array(widgets.enumerated()), id: \.element.id) { index, widget in
                    NavigationLink {
                        TileEditor(widgetID: widget.id, entities: entities)
                    } label: {
                        LabeledContent(title(widget), value: "\(Self.kinds.first { $0.type == widget.type }?.name ?? widget.type) · \(widget.w)×\(widget.h)")
                    }
                }
            }
            Section("Add a tile") {
                ForEach(Self.kinds, id: \.type) { kind in
                    Button(kind.name) { add(kind, widgets: widgets) }
                }
            }
        }
        .navigationTitle("Tiles")
        .task {
            if let api = model.api { entities = (try? await api.entities()) ?? [] }
        }
    }

    private func title(_ widget: Widget) -> String {
        widget.name ?? model.home.entity(widget.entity)?.name ?? entities.first { $0.id == widget.entity }?.name ?? (Self.kinds.first { $0.type == widget.type }?.name ?? widget.type)
    }

    /// A new tile starts with the first thing of its kind that isn't on the face already.
    private func add(_ kind: (type: String, name: String, domain: String?, w: Int, h: Int), widgets: [Widget]) {
        let used = Set(widgets.compactMap(\.entity))
        let candidates = kind.domain.map { domain in entities.filter { $0.id.hasPrefix(domain + ".") } } ?? []
        let entity = (candidates.first { !used.contains($0.id) } ?? candidates.first)?.id
        let id = "\(kind.type)-\(String(Int(Date.now.timeIntervalSince1970), radix: 36))"
        model.editWidgets { list in
            var tile: [String: Any] = ["id": id, "type": kind.type, "col": 1, "row": 1, "w": kind.w, "h": kind.h]
            if let entity { tile["entity"] = entity }
            list.append(tile)
        }
    }
}

/// One tile's settings.
struct TileEditor: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let widgetID: String
    let entities: [NamedEntity]
    @State private var name = ""

    var body: some View {
        let widgets = model.layout?.faces.first?.widgets ?? []
        let index = widgets.firstIndex { $0.id == widgetID }
        List {
            if let index {
                let widget = widgets[index]
                let domain = TilesEditor.kinds.first { $0.type == widget.type }?.domain
                if let domain {
                    Choice("Shows", selection: Binding(get: { widget.entity ?? "" }, set: { value in change { $0["entity"] = value } }), options: (entities.filter { $0.id.hasPrefix(domain + ".") }).map { ($0.id, $0.name) })
                }
                TextField("Name (leave empty for its own)", text: $name)
                    .onSubmit {
                        let chosen = name.trimmingCharacters(in: .whitespaces)
                        change { tile in
                            if chosen.isEmpty { tile.removeValue(forKey: "name") } else { tile["name"] = chosen }
                        }
                    }
                    .onAppear { name = widget.name ?? "" }
                Choice("Size", selection: Binding(get: { "\(widget.w)x\(widget.h)" }, set: { value in
                    let parts = value.split(separator: "x").compactMap { Int($0) }
                    if parts.count == 2 { change { $0["w"] = parts[0]; $0["h"] = parts[1] } }
                }), options: [("1x1", "Small")] + [("2x1", "Wide")] + [("1x2", "Tall")] + [("2x2", "Large")] + [("3x1", "Extra wide")] + [("3x2", "Extra large")])
                if widget.type == "climate" {
                    Choice("Style", selection: Binding(get: { widget.style ?? "reading" }, set: { value in change { $0["style"] = value } }), options: [("reading", "Reading")] + [("dial", "Dial")] + [("both", "Set and inside")])
                }
                if widget.type == "clock" {
                    Choice("Style", selection: Binding(get: { widget.style ?? "analog" }, set: { value in change { $0["style"] = value } }), options: [("analog", "Analog")] + [("numerals", "Numerals")] + [("digital", "Digital")] + [("date", "Date")])
                }
                Section("Position") {
                    Button("Move earlier") { move(by: -1) }.disabled(index == 0)
                    Button("Move later") { move(by: 1) }.disabled(index == widgets.count - 1)
                }
                Section {
                    Button("Remove this tile", role: .destructive) {
                        model.editWidgets { list in list.removeAll { ($0["id"] as? String) == widgetID } }
                        dismiss()
                    }
                }
            }
        }
        .navigationTitle("Tile")
    }

    private func change(_ update: @escaping (inout [String: Any]) -> Void) {
        model.editWidgets { list in
            if let index = list.firstIndex(where: { ($0["id"] as? String) == widgetID }) { update(&list[index]) }
        }
    }

    private func move(by step: Int) {
        model.editWidgets { list in
            guard let index = list.firstIndex(where: { ($0["id"] as? String) == widgetID }) else { return }
            let target = index + step
            guard list.indices.contains(target) else { return }
            list.swapAt(index, target)
        }
    }
}

/// One setting with a short list of answers. It opens the list on its own screen and marks
/// the current answer.
struct Choice<Value: Hashable>: View {
    let title: String
    @Binding var selection: Value
    let options: [(Value, String)]

    init(_ title: String, selection: Binding<Value>, options: [(Value, String)]) {
        self.title = title
        _selection = selection
        self.options = options
    }

    var body: some View {
        NavigationLink {
            ChoiceList(title: title, selection: $selection, options: options)
        } label: {
            LabeledContent(title, value: options.first { $0.0 == selection }?.1 ?? "")
        }
    }
}

private struct ChoiceList<Value: Hashable>: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    @Binding var selection: Value
    let options: [(Value, String)]

    var body: some View {
        List {
            ForEach(Array(options.enumerated()), id: \.offset) { _, option in
                Button {
                    selection = option.0
                    dismiss()
                } label: {
                    HStack {
                        Text(option.1)
                        Spacer()
                        if option.0 == selection { Image(systemName: "checkmark").fontWeight(.bold) }
                    }
                }
            }
        }
        .navigationTitle(title)
    }
}

/// Every standby face, drawn live and small, to choose between.
struct FaceGallery: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            if let layout = model.layout {
                let current = StandbyFace.resolve(layout.standby.active)
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(400), spacing: 44), count: 4), spacing: 76) {
                    ForEach(StandbyFace.allCases, id: \.self) { face in
                        Button {
                            model.editStandby { $0["active"] = face.rawValue }
                            dismiss()
                        } label: {
                            FacePreview(face: face, layout: layout, width: 400)
                                .overlay(alignment: .topTrailing) {
                                    if face == current {
                                        Image(systemName: "checkmark.circle.fill").font(.system(size: 40)).foregroundStyle(.white, .blue).padding(10)
                                    }
                                }
                        }
                        .buttonStyle(.card)
                        .overlay(alignment: .bottom) {
                            Text(face.title).font(.system(size: 26, weight: .semibold)).offset(y: 48).allowsHitTesting(false)
                        }
                    }
                }
                .padding(.horizontal, 80)
                .padding(.top, 40)
                .padding(.bottom, 100)
            }
        }
        .navigationTitle("Standby face")
    }
}

/// Where the weather is for: found by name, or the home's own location. Hearth fetches the
/// weather itself, so a home with no weather source in Home Assistant still has one.
struct WeatherPlaceScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var found: [WeatherPlace] = []
    @State private var note: String?
    @State private var busy = false

    var body: some View {
        List {
            Section {
                TextField("City or town", text: $name)
                    .onSubmit { Task { await search() } }
                Button("Use my home's location") {
                    Task {
                        busy = true
                        if let here = try? await model.api?.weatherHome() { choose(here) } else { note = "Home Assistant has no location set. Search for your city instead." }
                        busy = false
                    }
                }
                .disabled(busy)
            } footer: {
                Text(note ?? "Only the place's rounded position is sent to the weather service.")
            }
            if !found.isEmpty {
                Section("Places") {
                    ForEach(found, id: \.self) { place in
                        Button(place.name) { choose(place) }
                    }
                }
            }
            if model.layout?.weather != nil {
                Section {
                    Button("Stop showing weather", role: .destructive) {
                        model.edit { layout in
                            layout.removeValue(forKey: "weather")
                            var context = layout["context"] as? [String: Any] ?? [:]
                            if context["weather"] as? String == "weather.hearth" { context.removeValue(forKey: "weather") }
                            layout["context"] = context
                        }
                        dismiss()
                    }
                }
            }
        }
        .navigationTitle("Weather")
    }

    private func search() async {
        let wanted = name.trimmingCharacters(in: .whitespaces)
        guard wanted.count >= 2, let api = model.api else { return }
        busy = true
        found = (try? await api.weatherPlaces(named: wanted)) ?? []
        note = found.isEmpty ? "No place by that name. Try a nearby city." : nil
        busy = false
    }

    private func choose(_ place: WeatherPlace) {
        let unit = model.layout?.weather?.unit ?? "F"
        model.edit { layout in
            layout["weather"] = ["name": place.name, "latitude": place.latitude, "longitude": place.longitude, "unit": unit]
            // standby faces and weather tiles follow this unless the home has a source of its own
            var context = layout["context"] as? [String: Any] ?? [:]
            if context["weather"] == nil || context["weather"] as? String == "weather.hearth" { context["weather"] = "weather.hearth" }
            layout["context"] = context
        }
        Task { try? await Task.sleep(for: .seconds(1.5)); await model.home.refreshOwnWeather() }
        dismiss()
    }
}

import SwiftUI

@main
struct HearthTVApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
        }
    }
}

/// What the whole app shares: which server it talks to, the layout it draws, and the home's state.
@Observable
final class AppModel {
    private(set) var api: HearthAPI?
    private(set) var layout: BoardLayout?
    private(set) var problem: String?
    var standby = false
    /// The layout with every field the server holds, for drawing a change before it is saved.
    private var wholeLayout: [String: Any]?
    private var saving: Task<Void, Never>?
    private var saves = 0
    /// The tile being moved round the grid with the remote, if any.
    var movingTile: String?
    /// A face to show instead of the saved one: `-standby flip` on launch, for looking at a face.
    private(set) var standbyOverride: String?
    /// Art face choices to use instead of the saved ones: `-art frame=oak,mat=wide`, and a
    /// painting to start on: `-art-step 3`. For looking at how combinations hang.
    private(set) var artOverride: [String: String] = [:]
    private(set) var artStepOverride = 0
    /// Who uses Hearth and where its screens are, as the server has them.
    private(set) var people: People?
    /// The "Who's this?" screen is up.
    var choosingProfile = false
    let home = HomeStore()

    private var lastActivity = Date.now
    private static let addressKey = "hearth.server"

    var savedAddress: String { UserDefaults.standard.string(forKey: Self.addressKey) ?? "" }

    /// Try an address; on success it is remembered and the layout is loaded.
    func connect(to address: String) async -> Bool {
        guard let candidate = HearthAPI(address: address) else {
            problem = "That doesn't look like an address."
            return false
        }
        guard await candidate.reachable() else {
            problem = "No Hearth server answered at \(candidate.base.absoluteString)."
            return false
        }
        UserDefaults.standard.set(candidate.base.absoluteString, forKey: Self.addressKey)
        api = candidate
        problem = nil
        await loadPeople()
        await refreshLayout()
        return true
    }

    /// True while showing the built-in demo home.
    var inDemo: Bool { api?.demo != nil }

    /// A fictional home, with no server and nothing real to switch.
    func startDemo() async {
        guard let demo = DemoHome() else {
            problem = "The demo couldn't be loaded."
            return
        }
        api = HearthAPI(demo: demo)
        problem = nil
        if let (fresh, whole) = try? await api?.wholeLayout() {
            wholeLayout = whole
            layout = fresh
            home.startDemo(demo)
        }
    }

    func forgetServer() {
        UserDefaults.standard.removeObject(forKey: Self.addressKey)
        home.stop()
        api = nil
        layout = nil
    }

    /// Pick up whatever was last arranged on another screen.
    func refreshLayout() async {
        guard let api else { return }
        do {
            let (fresh, whole) = try await api.wholeLayout()
            wholeLayout = whole
            if fresh != layout {
                layout = fresh
                if api.demo == nil { home.start(api: api, entities: fresh.entityIDs) }
            }
            problem = nil
        } catch URLError.userAuthenticationRequired {
            // this person's profile is locked on this screen: back to the home's, and ask
            UserDefaults.standard.removeObject(forKey: "hearth.person")
            applyWho()
            choosingProfile = true
            if let (fresh, whole) = try? await api.wholeLayout() {
                wholeLayout = whole
                layout = fresh
            }
        } catch {
            if layout == nil { problem = "The server's layout couldn't be read." }
        }
    }

    /// Change the layout on the server, then draw the result. Every screen showing this home
    /// picks the change up.
    func edit(_ change: @escaping (inout [String: Any]) -> Void) {
        guard let api else { return }
        // Draw the change at once, from our own copy of the layout...
        if var whole = wholeLayout {
            change(&whole)
            wholeLayout = whole
            if let data = try? JSONSerialization.data(withJSONObject: whole), let now = try? JSONDecoder().decode(BoardLayout.self, from: data) { layout = now }
        }
        // ...then send it, one change after another so none overtakes the one before, and
        // read the layout back only when nothing more is waiting to go.
        saves += 1
        let earlier = saving
        saving = Task {
            await earlier?.value
            try? await api.changeLayout(change)
            saves -= 1
            if saves == 0 { await refreshLayout() }
        }
    }

    /// Change something about the home face (its color, pattern, glass, grid).
    func editFace(_ change: @escaping (inout [String: Any]) -> Void) {
        edit { layout in
            guard var faces = layout["faces"] as? [[String: Any]], !faces.isEmpty else { return }
            change(&faces[0])
            layout["faces"] = faces
        }
    }

    func editStandby(_ change: @escaping (inout [String: Any]) -> Void) {
        edit { layout in
            var standby = layout["standby"] as? [String: Any] ?? [:]
            change(&standby)
            layout["standby"] = standby
        }
    }

    /// Change one tile, or (returning nil) remove it.
    func editWidgets(_ change: @escaping (inout [[String: Any]]) -> Void) {
        editFace { face in
            var widgets = face["widgets"] as? [[String: Any]] ?? []
            change(&widgets)
            face["widgets"] = widgets
        }
    }

    /// Anything the person does restarts the countdown to standby.
    func touch() {
        lastActivity = .now
        standby = false
    }

    // MARK: Profiles

    /// The person whose layout this screen shows; nil is the home's shared one.
    var person: String? { UserDefaults.standard.string(forKey: "hearth.person") }
    var place: String? { UserDefaults.standard.string(forKey: "hearth.place") }
    private var keys: [String: String] { UserDefaults.standard.dictionary(forKey: "hearth.keys") as? [String: String] ?? [:] }
    func hasKey(for person: String) -> Bool { !(keys[person] ?? "").isEmpty }

    /// Tell the server whose layout is meant from now on.
    private func applyWho() {
        api?.who = HearthAPI.Who(person: person, place: place, key: person.flatMap { keys[$0] })
    }

    /// Learn who there is. The first time on this screen, with people to choose between, ask.
    func loadPeople() async {
        applyWho()
        people = try? await api?.people()
        if let people {
            if let person, !people.people.contains(where: { $0.id == person }) { UserDefaults.standard.removeObject(forKey: "hearth.person") }
            if let place, !people.places.contains(where: { $0.id == place }) { UserDefaults.standard.removeObject(forKey: "hearth.place") }
            applyWho()
            if !people.people.isEmpty, !UserDefaults.standard.bool(forKey: "hearth.asked") { choosingProfile = true }
        }
    }

    func choose(person: String?) async {
        UserDefaults.standard.set(person, forKey: "hearth.person")
        UserDefaults.standard.set(true, forKey: "hearth.asked")
        applyWho()
        wholeLayout = nil
        await refreshLayout()
    }

    func choose(place: String?) async {
        UserDefaults.standard.set(place, forKey: "hearth.place")
        applyWho()
        wholeLayout = nil
        await refreshLayout()
    }

    /// Try a PIN for a person. True when it opened their profile here.
    func unlock(_ person: String, pin: String) async -> Bool {
        guard let key = await api?.unlock(person, pin: pin) else { return false }
        remember(key: key, for: person)
        return true
    }

    private func remember(key: String, for person: String) {
        var all = keys
        all[person] = key.isEmpty ? nil : key
        UserDefaults.standard.set(all, forKey: "hearth.keys")
        applyWho()
    }

    /// Change who and where; returns an error to show, if any.
    func editPeople(_ action: [String: Any]) async -> String? {
        guard let api else { return nil }
        let (key, error) = await api.editPeople(action)
        if error == nil, action["do"] as? String == "set-pin", let person = action["person"] as? String { remember(key: key ?? "", for: person) }
        people = try? await api.people()
        if error == nil, action["do"] as? String == "place-mode" {
            wholeLayout = nil
            await refreshLayout()
        }
        return error
    }

    func readArtArguments(_ arguments: [String]) {
        if let index = arguments.firstIndex(of: "-art"), index + 1 < arguments.count {
            for pair in arguments[index + 1].split(separator: ",") {
                let parts = pair.split(separator: "=", maxSplits: 1).map(String.init)
                if parts.count == 2 { artOverride[parts[0]] = parts[1] }
            }
        }
        if let index = arguments.firstIndex(of: "-art-step"), index + 1 < arguments.count { artStepOverride = Int(arguments[index + 1]) ?? 0 }
    }

    func showStandby(face: String) {
        standbyOverride = face
        standby = true
    }

    func startStandby() {
        standby = true
    }

    func checkIdle() {
        guard let seconds = layout?.standby.idleSeconds, seconds > 0, !standby else { return }
        if Date.now.timeIntervalSince(lastActivity) >= Double(seconds) { standby = true }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model
    @State private var starting = true

    var body: some View {
        ZStack {
            if let layout = model.layout, let face = layout.faces.first {
                if !model.standby && !model.choosingProfile {
                    // Not drawn under standby: a press that wakes the screen can't also flip a light.
                    HomeView(layout: layout, face: face)
                } else {
                    Color.black.ignoresSafeArea()
                }
                if model.standby {
                    StandbyView(layout: layout)
                        .transition(.opacity)
                }
                if model.choosingProfile {
                    ProfilePicker()
                        .transition(.opacity)
                }
            } else if starting || (!model.savedAddress.isEmpty && model.api == nil && model.problem == nil) {
                Color.black.ignoresSafeArea()
            } else {
                SetupView()
            }
        }
        .animation(.easeInOut(duration: 0.5), value: model.standby)
        .task {
            // -demo opens straight into the demo home, for screenshots and tests.
            let arguments = ProcessInfo.processInfo.arguments
            // -forget-profile starts as a screen nobody has used: for tests
            if arguments.contains("-forget-profile") { ["hearth.person", "hearth.place", "hearth.keys", "hearth.asked"].forEach(UserDefaults.standard.removeObject(forKey:)) }
            if arguments.contains("-demo") {
                await model.startDemo()
                model.readArtArguments(arguments)
                if let index = arguments.firstIndex(of: "-standby"), index + 1 < arguments.count { model.showStandby(face: arguments[index + 1]) }
            } else if !model.savedAddress.isEmpty {
                _ = await model.connect(to: model.savedAddress)
            }
            starting = false
            // Keep in step with edits made elsewhere, and watch for idleness.
            var beat = 0
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(5))
                beat += 1
                model.checkIdle()
                if beat % 6 == 0 { await model.refreshLayout() }
                if beat % 60 == 0 { await model.home.refreshOwnWeather() }
            }
        }
    }
}

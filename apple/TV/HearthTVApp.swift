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
        await refreshLayout()
        return true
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
            let fresh = try await api.layout()
            if fresh != layout {
                layout = fresh
                home.start(api: api, entities: fresh.entityIDs)
            }
            problem = nil
        } catch {
            if layout == nil { problem = "The server's layout couldn't be read." }
        }
    }

    /// Anything the person does restarts the countdown to standby.
    func touch() {
        lastActivity = .now
        standby = false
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
                if !model.standby {
                    // Not drawn under standby: a press that wakes the screen can't also flip a light.
                    HomeView(layout: layout, face: face)
                } else {
                    Color.black.ignoresSafeArea()
                }
                if model.standby {
                    StandbyView(layout: layout)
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
            if !model.savedAddress.isEmpty { _ = await model.connect(to: model.savedAddress) }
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

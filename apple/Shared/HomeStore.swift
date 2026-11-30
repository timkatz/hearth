import Foundation
import Observation

/// The live state of the home as this screen sees it, and the way to change it. It speaks
/// Hearth's own small protocol: subscribe to entities, receive changes, call an action.
@Observable
final class HomeStore {
    private(set) var entities: [String: Entity] = [:]
    private(set) var connected = false

    private var api: HearthAPI?
    private var wanted: [String] = []
    private var socket: URLSessionWebSocketTask?
    private var nextCallID = 1

    func entity(_ id: String?) -> Entity? {
        guard let id else { return nil }
        return entities[id]
    }

    /// The entity only if its device can be reached right now.
    func live(_ id: String?) -> Entity? {
        guard let entity = entity(id), entity.isLive else { return nil }
        return entity
    }

    func start(api: HearthAPI, entities ids: [String]) {
        let moved = self.api?.base != api.base
        self.api = api
        wanted = ids
        if moved || socket == nil {
            socket?.cancel(with: .goingAway, reason: nil)
            connect()
        } else {
            send(["type": "subscribe", "entities": ids])
        }
        Task { await refreshOwnWeather() }
    }

    /// The demo home: its entities are loaded once, and actions change them here only.
    func startDemo(_ demo: DemoHome) {
        stop()
        api = nil
        entities = Dictionary(uniqueKeysWithValues: demo.entities.map { ($0.id, $0) })
        connected = true
    }

    func stop() {
        socket?.cancel(with: .goingAway, reason: nil)
        socket = nil
        connected = false
    }

    /// Run an action. The screen changes at once; the server's next report confirms or corrects it.
    func call(_ entityID: String, _ service: String, data: [String: Any] = [:]) {
        guard let entity = entities[entityID] else { return }
        var message: [String: Any] = [
            "type": "call",
            "id": String(nextCallID),
            "domain": entity.domain,
            "service": service,
            "entityId": entityID,
        ]
        if !data.isEmpty { message["data"] = data }
        nextCallID += 1
        send(message)
        if let guess = Self.predict(entity, service, data) { entities[entityID] = guess }
    }

    /// What an action will most likely do, so a tap is answered without waiting for the home.
    private static func predict(_ entity: Entity, _ service: String, _ data: [String: Any]) -> Entity? {
        var next = entity
        switch (entity.domain, service) {
        case ("light", "toggle"), ("fan", "toggle"), ("switch", "toggle"):
            next.state = entity.state == "on" ? "off" : "on"
        case ("lock", "lock"): next.state = "locked"
        case ("lock", "unlock"): next.state = "unlocked"
        case ("cover", "open_cover"): next.state = "open"
        case ("cover", "close_cover"): next.state = "closed"
        case ("media_player", "media_play_pause"):
            next.state = entity.state == "playing" ? "paused" : "playing"
        case ("climate", "set_temperature"):
            if let target = data["temperature"] as? Double { next.attributes["temperature"] = .number(target) }
        default: return nil
        }
        return next
    }

    private func connect() {
        guard let api else { return }
        let task = URLSession.shared.webSocketTask(with: api.socketURL)
        socket = task
        task.resume()
        send(["type": "subscribe", "entities": wanted])
        Task { await self.receive(on: task) }
    }

    private func receive(on task: URLSessionWebSocketTask) async {
        struct Incoming: Decodable {
            let type: String
            let entities: [Entity]?
        }
        while task === socket {
            do {
                let message = try await task.receive()
                let data: Data
                switch message {
                case .string(let text): data = Data(text.utf8)
                case .data(let bytes): data = bytes
                @unknown default: continue
                }
                guard let incoming = try? JSONDecoder().decode(Incoming.self, from: data) else { continue }
                connected = true
                if incoming.type == "entities" {
                    for entity in incoming.entities ?? [] { entities[entity.id] = entity }
                }
            } catch {
                // The server restarted or the network dropped: wait, then try again.
                guard task === socket else { return }
                connected = false
                try? await Task.sleep(for: .seconds(3))
                if task === socket { connect() }
                return
            }
        }
    }

    private func send(_ message: [String: Any]) {
        guard let socket, let data = try? JSONSerialization.data(withJSONObject: message),
              let text = String(data: data, encoding: .utf8) else { return }
        socket.send(.string(text)) { _ in }
    }

    /// Hearth's own weather is fetched rather than pushed; it joins the entities as one more.
    func refreshOwnWeather() async {
        guard let api, let weather = try? await api.weather() else { return }
        entities[weather.id] = weather
    }
}

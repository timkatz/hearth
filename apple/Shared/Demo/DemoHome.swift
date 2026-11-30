import Foundation

/// A fictional home for trying Hearth without a server. It is bundled with the app and held
/// in memory: changes made in the demo last until it is left.
final class DemoHome: @unchecked Sendable {
    private var root: [String: Any]

    init?() {
        guard let url = Bundle.main.url(forResource: "DemoHome", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let parsed = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        root = parsed
    }

    var layout: [String: Any] {
        get { root["layout"] as? [String: Any] ?? [:] }
        set { root["layout"] = newValue }
    }

    var entities: [Entity] {
        guard let data = try? JSONSerialization.data(withJSONObject: root["entities"] ?? []) else { return [] }
        return (try? JSONDecoder().decode([Entity].self, from: data)) ?? []
    }

    /// What the server would answer for a path, from the fixture.
    func answer(_ path: String, _ query: [String: String]) -> Data? {
        let value: Any?
        switch path {
        case "healthz": value = ["ok": true]
        case "api/layout": value = layout
        case "api/energy": value = root["energy"]
        case "api/list": value = (root["lists"] as? [String: Any])?[query["entity"] ?? ""] ?? []
        case "api/events": value = (root["events"] as? [String: Any])?[query["entity"] ?? ""] ?? []
        case "api/art":
            let playlists = (layout["standby"] as? [String: Any])?["playlists"] as? [[String: Any]] ?? []
            if let collection = query["collection"] {
                value = collection.hasPrefix("playlist:") ? (playlists.first { ($0["id"] as? String) == String(collection.dropFirst(9)) }?["works"] ?? []) : root["art"]
            } else {
                value = playlists.map { ["id": "playlist:\($0["id"] as? String ?? "")", "name": $0["name"] ?? ""] } + (root["collections"] as? [[String: Any]] ?? [])
            }
        case "api/entities": value = (root["entities"] as? [[String: Any]] ?? []).map { ["id": $0["id"] ?? "", "name": $0["name"] ?? "", "state": $0["state"] ?? ""] }
        case "api/weather": value = NSNull()
        default: value = nil
        }
        guard let value else { return nil }
        return try? JSONSerialization.data(withJSONObject: value, options: [.fragmentsAllowed])
    }
}

import XCTest

/// Drives the app with the remote, the way a person would, and saves what the screen showed.
/// Run against a Hearth server serving the sample home on this Mac:
///   HA_URL= HA_TOKEN= PORT=8788 bun run server/index.ts
final class RemoteTests: XCTestCase {
    private let remote = XCUIRemote.shared
    private var shots: String { ProcessInfo.processInfo.environment["HEARTH_SHOTS"] ?? NSTemporaryDirectory() }

    private func shot(_ name: String) {
        let png = XCUIScreen.main.screenshot().pngRepresentation
        try? png.write(to: URL(fileURLWithPath: shots).appendingPathComponent("\(name).png"))
    }

    private func press(_ button: XCUIRemote.Button, _ times: Int = 1) {
        for _ in 0..<times {
            remote.press(button)
            usleep(450_000)
        }
    }

    @MainActor
    func testWalkTheHome() {
        let app = XCUIApplication()
        app.launchArguments = ["-hearth.server", "http://localhost:8788"]
        app.launch()
        sleep(8)
        shot("1-start")

        press(.right, 4) // along the top row to its last tile
        shot("2-top-right")
        press(.select) // a light: toggles
        sleep(1)
        shot("3-pressed")
        press(.select)

        press(.down, 3) // down the right-hand side
        shot("4-bottom-right")
        press(.left, 5) // and back across the bottom
        shot("5-bottom-left")

        remote.press(.select, forDuration: 1.0) // hold: the tile's card
        sleep(2)
        shot("6-held")
        press(.menu)
        sleep(1)

        press(.up, 4) // up past the top row: the bar
        shot("7-bar")
        press(.right) // Home -> Cameras
        press(.select)
        sleep(4)
        shot("8-cameras")
        press(.down)
        press(.select) // a camera, full screen
        sleep(3)
        shot("9-camera-open")
        press(.menu)
        sleep(1)
        press(.menu) // back from the cameras goes home
        sleep(1)
        shot("10-back-home")
        press(.up, 4)
        press(.right, 3) // along the bar to Settings
        press(.select)
        sleep(2)
        shot("11-settings")
        press(.menu)
        sleep(1)
        press(.left) // Standby
        press(.select)
        sleep(2)
        shot("12-standby")
        press(.select)
        sleep(2)
        shot("13-awake")
    }
}

import XCTest

/// Drives the app with the remote, the way a person would, and saves what the screen showed.
/// It runs in the built-in demo home, so it needs no server and switches nothing real.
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
        app.launchArguments = ["-demo"] // the bundled demo home: no server needed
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
        press(.select) // Wallpaper: color and pattern
        sleep(2)
        shot("12-wallpaper")
        press(.menu)
        sleep(1)
        press(.menu)
        sleep(1)
        press(.left) // Standby
        press(.select)
        sleep(2)
        shot("13-standby")
        press(.right) // the next face
        sleep(3)
        shot("14-analog")
        press(.right) // Art
        sleep(9)
        shot("15-art")
        press(.down) // another painting
        sleep(6)
        shot("16-art-next")
        remote.press(.select, forDuration: 1.0) // hold: standby options
        sleep(2)
        shot("17-standby-options")
        press(.menu)
        sleep(1)
        press(.left, 2) // back to the first face, as it was
        sleep(2)
        press(.select) // wake
        sleep(2)
        shot("18-awake")
    }

    /// Opening a card with Play/Pause, then carrying a tile to a new place.
    @MainActor
    func testMoveATile() {
        let app = XCUIApplication()
        app.launchArguments = ["-demo"]
        app.launch()
        sleep(6)
        press(.right, 2) // the first light
        shot("m1-before")
        press(.playPause) // its card, without holding
        sleep(2)
        shot("m2-card")
        press(.down) // to the row with Done, Move, size, Remove
        press(.right) // Move
        shot("m3-on-move")
        press(.select)
        sleep(2)
        shot("m4-moving")
        press(.down) // carry it down a row
        sleep(2)
        shot("m5-moved")
        press(.select) // set it down
        sleep(1)
        shot("m6-set-down")
    }

    /// Every screen Settings leads to.
    @MainActor
    func testSettingsScreens() {
        let app = XCUIApplication()
        app.launchArguments = ["-demo"]
        app.launch()
        sleep(6)
        press(.up)
        press(.right, 3)
        press(.select)
        sleep(2)
        press(.down, 2) // Tiles
        shot("s1-on-tiles")
        press(.select)
        sleep(2)
        shot("s2-tiles")
        press(.select) // the first tile
        sleep(2)
        shot("s3-tile")
        press(.menu)
        sleep(1)
        press(.menu)
        sleep(1)
        press(.down, 4) // Faces and options
        shot("s4-on-standby")
        press(.select)
        sleep(3)
        shot("s5-standby")
        press(.select) // Face: the gallery
        sleep(4)
        shot("s6-gallery")
        press(.menu)
        sleep(1)
        press(.down)
        press(.select) // Starts after: a list of answers
        sleep(2)
        shot("s7-choice")
    }

    /// Back in standby returns to the dashboard; it does not leave the app.
    @MainActor
    func testBackLeavesStandby() {
        let app = XCUIApplication()
        app.launchArguments = ["-demo", "-standby", "flip"]
        app.launch()
        sleep(6)
        shot("b1-standby")
        press(.menu)
        sleep(2)
        shot("b2-after-back")
        XCTAssertEqual(app.state, .runningForeground, "Back left the app")
    }

    /// Making a playlist and putting two paintings in it, with the remote.
    @MainActor
    func testMakeAPlaylist() {
        let app = XCUIApplication()
        app.launchArguments = ["-demo"]
        app.launch()
        sleep(6)
        press(.up)
        press(.right, 3)
        press(.select) // Settings
        sleep(2)
        press(.down, 6) // Faces and options
        press(.select)
        sleep(3)
        press(.down, 2) // Playlists of paintings
        shot("p1-on-playlists")
        press(.select)
        sleep(2)
        press(.select) // New playlist
        sleep(2)
        shot("p2-made")
        press(.up)
        press(.select) // open it
        sleep(5)
        shot("p3-editor")
        press(.down, 2) // past the sources, to the paintings
        press(.select)
        press(.right)
        press(.select)
        sleep(2)
        shot("p4-two-added")
    }

    /// The remote for another television: open it, take the pad, send a few moves, give it back.
    @MainActor
    func testTheRemoteTile() {
        let app = XCUIApplication()
        app.launchArguments = ["-demo"]
        app.launch()
        sleep(6)
        press(.down, 6) // the last tile, bottom left
        shot("r1-on-remote")
        press(.select)
        sleep(2)
        shot("r2-card")
        press(.select) // take control
        press(.right)
        press(.down)
        press(.select)
        shot("r3-engaged")
        press(.menu) // give it back
        sleep(1)
        shot("r4-released")
        XCTAssertEqual(app.state, .runningForeground)
    }

    /// Profiles, against a mock Hearth server on this Mac (never a real home). Runs only
    /// when TEST_RUNNER_HEARTH_MOCK names the server, which must have people to choose from.
    @MainActor
    func testProfilesAgainstTheMock() throws {
        guard let server = ProcessInfo.processInfo.environment["HEARTH_MOCK"] else { throw XCTSkip("no mock server named") }
        let app = XCUIApplication()
        app.launchArguments = ["-hearth.server", server, "-forget-profile"]
        app.launch()
        sleep(8)
        shot("u1-who")
        press(.select) // the first person
        sleep(4)
        shot("u2-their-home")
        press(.up)
        press(.right, 3)
        press(.select) // Settings
        sleep(2)
        press(.select) // Who and where
        sleep(2)
        shot("u3-profile")
    }
}

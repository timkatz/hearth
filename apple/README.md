# Hearth for Apple devices

Native apps that talk to a Hearth server. The Apple TV app is the first; iPad, iPhone and
Mac will share the code in `Shared/`.

```
Shared/   Models, the server client, the live entity store, colors and formatting.
TV/       The Apple TV app: setup, the home grid, tiles, the standby clock.
```

The apps never speak Home Assistant's API. They speak Hearth's own small protocol
(`shared/protocol.ts` in the repo root): subscribe to entities, receive changes, call an
action. The layout is the one the web app saves, so arranging tiles in a browser changes
what the TV shows.

## Build

Requires Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
cp Example.xcconfig Local.xcconfig   # then set your team id and bundle prefix
xcodegen generate
open Hearth.xcodeproj
```

Run the HearthTV scheme on an Apple TV or the tvOS simulator. On first launch, enter the
address of your Hearth server.

To check that it compiles without signing:

```sh
xcodebuild -project Hearth.xcodeproj -scheme HearthTV \
  -destination 'generic/platform=tvOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

## Demo

Choose **Try the demo** on the setup screen to open a fictional home with no server. Nothing
real is switched, and changes last until you leave it from Settings. The fixture is
`Shared/Demo/DemoHome.json`. Launching with `-demo` opens it directly, which is how the UI
test runs:

```sh
xcodebuild -project Hearth.xcodeproj -scheme HearthTV \
  -destination 'platform=tvOS Simulator,name=Apple TV 4K (4th generation)' \
  CODE_SIGNING_ALLOWED=NO test
```

The test drives the remote through the home, the cameras, Settings and the standby faces.
Set `TEST_RUNNER_HEARTH_SHOTS` to a folder to keep a screenshot of each step.

## On the Apple TV

- A bar across the top leads to Home, Cameras, Standby and Settings. Press up from the top
  row to reach it.

- Move between tiles with the remote. Press to act: a light toggles, a scene runs, music
  plays or pauses, the vacuum starts or goes home.
- Locking and closing take one press. Unlocking a door or opening the garage asks first.
- Press a thermostat to raise or lower its target.
- After the idle time set in Hearth's Settings, the standby clock appears. Any press
  brings the home back.

- Hold a tile for its card: every control it has, and its readings.
- Settings changes the wallpaper, glass, grid and tiles, and the standby face and options.
  Changes are saved to the server, so every screen showing this home follows.
- In standby, the arrows change the face. On the Art face, left and right turn through the
  paintings and up and down change the face. Hold for the standby options.

## Not built yet

- Dragging tiles to rearrange them (use Settings, Tiles, or a browser)
- Most of the web app's standby faces: the TV has Digital, Analog, Art and Night
- Voice

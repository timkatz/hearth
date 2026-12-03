# Hearth

A home dashboard for wall tablets, phones and TVs, in the style of Apple's home view, with Home Assistant behind it.

Hearth shows a face of glass tiles for the things you control (lights, climate, locks, scenes, music, cameras, a robot vacuum), the things you glance at (solar, a shared list, upcoming events), and a clock. When nobody is using it, it becomes a standby clock with a choice of faces. Everything is arranged by touch.

It is a proof of concept. The web app and server work against a real Home Assistant. Voice, the native Apple apps and the Fire tablet shell are not built yet.

![The home face](docs/screenshots/web-home.jpg)

| | |
| --- | --- |
| ![Editing: resize grips, remove badges and the edit bar](docs/screenshots/web-edit.jpg) | ![The wallpaper picker](docs/screenshots/web-wallpaper.jpg) |
| ![The Art standby face, framed](docs/screenshots/web-art.jpg) | ![The Complications standby face](docs/screenshots/web-complications.jpg) |
| ![Apple TV: the home](docs/screenshots/tv-home.jpg) | ![Apple TV: every camera](docs/screenshots/tv-cameras.jpg) |
| ![Apple TV: choosing a wallpaper](docs/screenshots/tv-wallpaper.jpg) | ![Apple TV: the Art face](docs/screenshots/tv-art.jpg) |

Every picture here is of the built-in sample home, which is fictional.

## What works

- **Home face.** A grid of widgets that reflows for tablets, phones held either way, and a folding phone open, closed or half-open.
- **Editing by touch.** Hold the wallpaper to rearrange: drag tiles, change what a tile shows, its name, size and style, add widgets, remove them.
- **Detail cards.** Hold a tile for its full controls and readings: a brightness bar, thermostat modes, vacuum actions, today's solar curve.
- **Wallpapers.** 12 colors by 12 patterns.
- **Standby.** 22 clock faces, including an Art face that hangs public-domain paintings from The Metropolitan Museum of Art. Swipe to change face, hold for the gallery.
- **Energy.** Flow, totals, hourly and live power views, from the sources set up in Home Assistant's Energy dashboard.
- **iCloud.** Sign in to an Apple Account from Settings to show its calendars and reminders lists.
- **Cameras.** A still picture refreshed every few seconds on the tile, and the live stream in the detail card.

## Run it

Requires [Bun](https://bun.sh).

```sh
bun install
bun run build
bun run start
```

Open http://localhost:8787. With no configuration it runs against a built-in sample home, so you can try everything without touching real devices.

For development, `bun run dev` runs the server and a hot-reloading web app at http://localhost:5173.

### Connect Home Assistant

Copy `.env.example` to `.env` and set:

```sh
HA_URL=https://your-home-assistant.example
HA_TOKEN=a long-lived access token
```

Create the token in Home Assistant under your profile, Security, Long-lived access tokens. The token stays on the server; browsers never see it.

Restart the server. Then hold the wallpaper, tap a tile, and choose which of your devices it shows. Your layout is saved to `layouts/local.json`, which is not committed.

### Connect iCloud (optional)

Calendars and reminders come from a small helper that signs in to one Apple Account. The server starts it by itself and keeps it running; outside the container that needs [uv](https://docs.astral.sh/uv/) installed. Sign in from Settings in Hearth.

On a Mac the password is stored in the system keychain; in the container it is not stored at all. The signed-in session is kept under `.cache/icloud` (or the data folder). The helper listens only on the server itself. Set `HEARTH_ICLOUD=off` to run without it.

Hearth has no sign-in of its own yet. Anyone who can reach the server can see and control what it shows, so keep it on a private network such as a tailnet.

## Run it as a service

`compose.yaml` runs Hearth and the iCloud helper in one container, with a Tailscale sidecar that puts it on your tailnet as `hearth`.

```sh
cp .env.example .env      # set HA_URL, HA_TOKEN, HEARTH_TZ and TS_AUTHKEY
docker compose up -d --build
curl http://hearth.<your-tailnet>.ts.net/healthz
```

Your layout, the iCloud session and cached paintings live in `HEARTH_DATA_ROOT` on the host. In the container the Apple password is never stored; the saved session carries on by itself, and when Apple ends it you sign in again from Settings.

Keep the app container on bridge networking. The sidecar shares its network, and on the host's network it would take over the host's own Tailscale.

## How it is built

```
server/         Bun and Hono. Holds the Home Assistant connection, serves the web app,
                stores layouts, relays cameras, history, energy, lists and events.
server/icloud/  The iCloud helper (Python).
shared/         The message protocol and layout schema, used by server and web app.
web/            The web app (Svelte 5).
layouts/        default.json is the sample layout; local.json is yours.
```

Clients never speak Home Assistant's API. They speak a small protocol of Hearth's own (`shared/protocol.ts`): subscribe to entities, receive changes, call an action. That keeps the Home Assistant token on the server and gives the planned Swift apps a few hundred lines to implement instead of a whole API.

Logic lives outside components where it can. The entity store, the prediction of what an action will do, the fold-posture detection and the time-in-words are plain TypeScript, each meant to port to Swift as one type.

A widget is one component in `web/src/widgets` plus a line in its index. A standby face is one component in `web/src/standby/faces` plus a line in its index.

## Useful addresses

These open the app in a given state, which helps when checking a layout:

| Address | Shows |
| --- | --- |
| `/?standby` or `/?standby=flip` | The standby clock, optionally a named face |
| `/?edit` | Edit mode |
| `/?detail=<widget id>` | A widget's detail card |
| `/?tint=coral&pattern=dusk` | Another wallpaper, without saving it |
| `/?posture=book` or `/?posture=laptop` | The half-open folding phone layouts |
| `/?clock=digital` | A clock style, without saving it |

## Checks

```sh
bun test         # unit tests
bun run check    # type check, including Svelte components
```

## Not built yet

- Voice, through Home Assistant Assist
- Native iOS and macOS apps (the Apple TV app has begun, in `apple/`), and the Android shell for Fire tablets
- Per-face fonts and widget slots on standby faces
- A sign-in for Hearth itself

## Licence

MIT. See [LICENSE](LICENSE).

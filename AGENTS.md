# Working on Hearth

Hearth is a home dashboard backed by Home Assistant: a Bun and Hono server (`server/`),
shared schemas (`shared/`), a Svelte 5 web app (`web/`) and native Apple apps in Swift
(`apple/`). The README covers what it does and how to run it. This file is how to work on it.

## Every change has an issue

Work is tracked in GitHub issues on this repository.

- **Before starting**, find the issue for the change (`gh issue list --search "..."`) or
  open one: a title that says what a person will see, a sentence or two on the problem,
  and labels. Something reported mid-task gets its own issue rather than riding along.
- **Commits name their issue.** End the message with `Refs #12` while work continues and
  `Closes #12` on the commit that finishes it, so pushing to `main` closes the issue.
- **A bug that is found and fixed in one go still gets an issue**, labelled `bug`, closed
  by the fix. The issue records what was wrong; the commit records what changed.
- **What is left undone becomes an open issue**, not a line in a chat. If something was
  built but not checked on a real device, say so in an issue.
- Labels: `bug` or `enhancement`, plus where it lives: `web`, `apple-tv`, `standby`,
  `art`, `server`, `documentation`, `accessibility`.

Issues 1 to 23 were written after the fact from the commit history, to give earlier work
the same record.

## Checking work

- `bun run check` and `bun test` before every commit.
- Look at what you built. The mock home (`HA_URL= HA_TOKEN= PORT=8788 HEARTH_ICLOUD=off bun
  run server/index.ts`) and the Apple TV app's demo (`-demo`) are fictional and safe to
  press. The server on port 8787 and the one on asgard control a real house: view them,
  but do not switch anything there unless asked.
- The Apple TV UI tests (`apple/TVUITests`) drive the remote through the demo home and
  can save a screenshot of each step. A screen that was not looked at is not checked.

## Building the Apple apps

The maintainer's Apple builds, signed or not, run on one designated build Mac, never on a
laptop. Its name is in the maintainer's private instructions; ask if you don't have it, and
don't write it in this public repository. Over SSH its login keychain is locked, so run
signed builds from its logged-in desktop session. See `apple/README.md` for the commands.

## Conventions

- Tiles measure themselves against their own cell (container queries on `.inner`), never
  the screen, and must hold up at Small, Wide, Tall and Large.
- A standby face's choices are declared in `web/src/standby/faces/index.ts`; the Apple TV
  app reads the same option ids, so a new choice is added in both places.
- Images of paintings are fetched only from the museums' own image hosts, through
  `/api/art/image`. Ask the museums' APIs slowly.
- Commits are authored with the GitHub noreply address.
- `.env`, `.cache`, `layouts/local.json`, `apple/Local.xcconfig` and `apple/build` stay
  out of git.

## Deploying

The web app and server run on asgard as a container beside a Tailscale sidecar; see
`compose.yaml` and the README. The app container stays on bridge networking.

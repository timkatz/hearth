import sharp from "sharp";
import { CHARACTERS, characterSvg } from "../shared/characters";
import { createProfiles } from "./profiles";
import { keptImage } from "./artImages";
import { Hono } from "hono";
import { createBunWebSocket, serveStatic } from "hono/bun";
import { join } from "node:path";
import { Layout } from "../shared/layout";
import { ClientMessage, type Entity, type ServerMessage } from "../shared/protocol";
import { artworks, COLLECTIONS, everything } from "./art";
import { createHaSource } from "./ha";
import { CALENDAR_ID, icloud, icloudChoices, icloudStatus, isIcloud, LIST_PREFIX, superviseIcloud } from "./icloud";
import { createMockSource } from "./mock";
import { cacheDir, localLayoutPath, profilesDir, sampleLayoutPath } from "./paths";
import type { EntitySource } from "./source";
import { searchPlaces, WEATHER_ID, weatherFor } from "./weather";

const port = Number(process.env.PORT ?? 8787);
// A real home's layout names its own entities, so it is kept apart from the sample and is
// only used when connected to Home Assistant.
const readLayoutPath = async () =>
  source.mode === "live" && (await Bun.file(localLayoutPath).exists()) ? localLayoutPath : sampleLayoutPath;

const { HA_URL, HA_TOKEN } = process.env;
const source: EntitySource = HA_URL && HA_TOKEN ? await createHaSource(HA_URL, HA_TOKEN) : createMockSource();
console.log(`hearth: ${source.mode === "live" ? `Home Assistant at ${HA_URL}` : "mock home (set HA_URL and HA_TOKEN for live)"}`);

void superviseIcloud();

const app = new Hono();

// For container health checks and deploy verification: up, and which home it is serving.
app.get("/healthz", (c) => c.json({ ok: true, mode: source.mode }));
const { upgradeWebSocket, websocket } = createBunWebSocket();

// In mock mode edits go to the sample, so the mock keeps working; a live home gets its own file.
const writeHomeLayout = (layout: Layout) => Bun.write(source.mode === "live" ? localLayoutPath : sampleLayoutPath, JSON.stringify(layout, null, 2) + "\n").then(() => {});
// The mock home's profiles are kept apart from a real home's.
const profiles = createProfiles(source.mode === "live" ? profilesDir : join(cacheDir, "mock-profiles"), readLayoutPath, writeHomeLayout);

// The layout for whoever is asking: a person's own, or the home's when no profile is named.
app.get("/api/layout", async (c) => {
  try {
    return c.json(await profiles.read(await profiles.who(c.req.raw.headers)));
  } catch {
    return c.json({ error: "locked" }, 401);
  }
});

app.put("/api/layout", async (c) => {
  const parsed = Layout.safeParse(await c.req.json());
  if (!parsed.success) return c.json({ error: parsed.error.message }, 400);
  try {
    const asker = await profiles.who(c.req.raw.headers);
    await profiles.write(asker, parsed.data);
    return c.json(await profiles.read(asker));
  } catch {
    return c.json({ error: "locked" }, 401);
  }
});

// Who uses Hearth and where its screens are. PIN hashes never leave the server.
app.get("/api/profiles", async (c) => c.json(await profiles.list()));
app.post("/api/profiles/unlock", async (c) => {
  const { person, pin } = await c.req.json().catch(() => ({}));
  const key = await profiles.unlock(String(person ?? ""), String(pin ?? ""));
  return key === null ? c.json({ error: "That PIN isn't right." }, 403) : c.json({ key });
});
// Hearth's own characters for a person's picture. A browser draws them itself; the Apple TV
// asks for each as a picture.
const drawn = new Map<string, Blob>();
app.get("/api/profiles/art", (c) => c.json(CHARACTERS.map(({ id, name }) => ({ id, name }))));
app.get("/api/profiles/art/:file", async (c) => {
  const character = CHARACTERS.find((item) => `${item.id}.png` === c.req.param("file"));
  if (!character) return c.text("no such character", 404);
  let picture = drawn.get(character.id);
  if (!picture) {
    picture = new Blob([new Uint8Array(await sharp(Buffer.from(characterSvg(character, 480))).png().toBuffer())], { type: "image/png" });
    drawn.set(character.id, picture);
  }
  return new Response(picture, { headers: { "content-type": "image/png", "cache-control": "public, max-age=86400" } });
});

// A person's photograph: set from a browser, shown wherever people are chosen between.
app.get("/api/profiles/photo/:id", async (c) => {
  const file = await profiles.photo(c.req.param("id"));
  return file ? new Response(Bun.file(file), { headers: { "content-type": "image/jpeg", "cache-control": "no-cache" } }) : c.text("no photograph", 404);
});
app.put("/api/profiles/photo/:id", async (c) => {
  const image = await c.req.arrayBuffer();
  if (image.byteLength > 12_000_000) return c.json({ error: "That picture is too large." }, 413);
  return (await profiles.setPhoto(c.req.param("id"), image, c.req.raw.headers)) ? c.json({ ok: true }) : c.json({ error: "That picture couldn't be used." }, 400);
});
app.post("/api/profiles", async (c) => {
  const result = await profiles.edit(await c.req.json().catch(() => ({})), c.req.raw.headers);
  return c.json(result, result.ok ? 200 : result.error === "locked" ? 401 : 400);
});

// Hearth's own weather, when a place has been chosen for it in Settings.
async function ownWeather(): Promise<Entity | null> {
  const layout = Layout.safeParse(await Bun.file(await readLayoutPath()).json());
  return layout.success && layout.data.weather ? weatherFor(layout.data.weather) : null;
}
app.get("/api/weather", async (c) => c.json(await ownWeather()));
app.get("/api/weather/search", async (c) => {
  const query = (c.req.query("q") ?? "").trim();
  return c.json(query.length < 2 ? [] : await searchPlaces(query).catch(() => []));
});
app.get("/api/weather/home", async (c) => {
  const place = await source.location().catch(() => null);
  // Rounded to about a kilometre: enough for weather, and no more exact than that.
  return c.json(place && { name: place.name, latitude: Math.round(place.latitude * 100) / 100, longitude: Math.round(place.longitude * 100) / 100 });
});

// What else is on the same device as an entity, for a card's extra controls and readings.
app.get("/api/related", async (c) => {
  const entity = c.req.query("entity") ?? "";
  return c.json(entity ? await source.siblings(entity).catch(() => []) : []);
});

// Every entity, slimmed to what a picker needs.
app.get("/api/entities", async (c) => {
  // ?icloud asks for just the iCloud lists and calendar, which is all a screen needs to name them.
  if (c.req.query("icloud") !== undefined) return c.json(await icloudChoices());
  const weather = await ownWeather();
  const own = weather ? [{ id: WEATHER_ID, name: `${weather.name} (Hearth weather)`, state: weather.state }] : [];
  return c.json([...source.list().map((e) => ({ id: e.id, name: e.name, state: e.state })), ...own, ...(await icloudChoices())]);
});

// Signing in to iCloud. The password passes straight through to the helper, which keeps it in the keychain.
app.get("/api/icloud/status", async (c) => c.json(await icloudStatus()));
app.post("/api/icloud/:step{signin|code|signout}", async (c) => {
  const result = await icloud<{ state: string }>(`/${c.req.param("step")}`, await c.req.json().catch(() => ({})));
  return c.json(result ?? { state: "unreachable" });
});

// Today's energy, as Home Assistant's Energy dashboard counts it.
app.get("/api/energy", async (c) => {
  try {
    return c.json(await source.energy());
  } catch (error) {
    return c.json({ error: error instanceof Error ? error.message : String(error) }, 502);
  }
});

// A camera's picture (or, with ?live, its stream), relayed from Home Assistant.
app.get("/api/camera", async (c) => {
  try {
    const upstream = await source.camera(c.req.query("entity") ?? "", c.req.query("live") !== undefined);
    if (!upstream.ok || !upstream.body) return c.json({ error: `The camera answered ${upstream.status}` }, 502);
    return new Response(upstream.body, {
      headers: { "content-type": upstream.headers.get("content-type") ?? "image/jpeg", "cache-control": "no-store" },
    });
  } catch (error) {
    return c.json({ error: error instanceof Error ? error.message : String(error) }, 502);
  }
});

// Paintings for the Art face: the collections on offer, or the works in one of them.
app.get("/api/art", async (c) => {
  const collection = c.req.query("collection");
  // the playlists this screen's profile can see: its own and those shared with it
  const playlists = async () => (await profiles.read(await profiles.who(c.req.raw.headers).catch(() => null))).standby.playlists;
  if (!collection) {
    return c.json([
      ...(await playlists()).map((list) => ({ id: `playlist:${list.id}`, name: list.name, playlist: true })),
      { id: "all", name: "Everything" },
      ...Object.entries(COLLECTIONS).map(([id, { name }]) => ({ id, name })),
    ]);
  }
  if (collection === "all") return c.json(await everything());
  if (collection.startsWith("playlist:")) return c.json((await profiles.playlist(collection.slice(9)))?.works ?? []);
  return c.json(await artworks(collection).catch(() => []));
});

// A painting's picture, fetched from the museum once and kept. Serving it from our own
// address lets the page examine its pixels (to trim a photographed frame), which a browser
// refuses for a picture from elsewhere. Only the museum's own image host is ever fetched.
app.get("/api/art/image", async (c) => {
  // w=480 asks for a thumbnail; anything else gets the picture at the size a screen needs
  const kept = c.req.query("w") === "480" ? await keptImage(c.req.query("u") ?? "", 480) : await keptImage(c.req.query("u") ?? "");
  if (!kept) return c.text("not a museum image, or the museum didn't answer", 502);
  return new Response(Bun.file(kept.file), { headers: { "content-type": "image/jpeg", "cache-control": "public, max-age=604800" } });
});

// What a list or a calendar holds. Both fail soft: a widget shows "unavailable" rather than breaking the page.
app.get("/api/list", async (c) => {
  try {
    const entity = c.req.query("entity") ?? "";
    if (isIcloud(entity)) return c.json((await icloud(`/list?id=${encodeURIComponent(entity.slice(LIST_PREFIX.length))}`)) ?? []);
    return c.json(await source.listItems(entity));
  } catch (error) {
    return c.json({ error: error instanceof Error ? error.message : String(error) }, 502);
  }
});

app.get("/api/events", async (c) => {
  try {
    const entity = c.req.query("entity") ?? "";
    const days = Number(c.req.query("days")) || 60;
    if (entity === CALENDAR_ID) return c.json((await icloud(`/events?days=${days}`)) ?? []);
    return c.json(await source.events(entity, days));
  } catch (error) {
    return c.json({ error: error instanceof Error ? error.message : String(error) }, 502);
  }
});

// Tick an entry on a list on or off, wherever the list lives.
app.post("/api/list/toggle", async (c) => {
  const { entity, item, done } = (await c.req.json()) as { entity: string; item: string; done: boolean };
  try {
    if (isIcloud(entity)) {
      const result = await icloud("/toggle", { id: item, done });
      return result ? c.json({ ok: true }) : c.json({ error: "iCloud did not accept the change" }, 502);
    }
    await source.call("todo", "update_item", entity, { item, status: done ? "completed" : "needs_action" });
    return c.json({ ok: true });
  } catch (error) {
    return c.json({ error: error instanceof Error ? error.message : String(error) }, 502);
  }
});

// A numeric entity's readings over the last `hours` (default: since local midnight).
app.get("/api/history", async (c) => {
  const entity = c.req.query("entity");
  if (!entity) return c.json({ error: "entity is required" }, 400);
  const hours = Number(c.req.query("hours"));
  const midnight = new Date();
  midnight.setHours(0, 0, 0, 0);
  const since = Number.isFinite(hours) && hours > 0 ? Date.now() - hours * 3600_000 : midnight.getTime();
  try {
    return c.json(await source.history(entity, since));
  } catch (error) {
    return c.json({ error: error instanceof Error ? error.message : String(error) }, 502);
  }
});

app.get(
  "/ws",
  upgradeWebSocket(() => {
    let subscribed = new Set<string>();
    let stop: (() => void) | undefined;
    return {
      onOpen(_event, ws) {
        const send = (message: ServerMessage) => ws.send(JSON.stringify(message));
        send({ type: "hello", mode: source.mode });
        stop = source.onChange((changed) => {
          const mine = changed.filter((e) => subscribed.has(e.id));
          if (mine.length) send({ type: "entities", entities: mine });
        });
      },
      async onMessage(event, ws) {
        const send = (message: ServerMessage) => ws.send(JSON.stringify(message));
        let message: ClientMessage;
        try {
          message = ClientMessage.parse(JSON.parse(String(event.data)));
        } catch {
          return; // not a message we understand; ignore it
        }
        if (message.type === "subscribe") {
          subscribed = new Set(message.entities);
          const known = message.entities.map((id) => source.get(id)).filter((e): e is Entity => !!e);
          send({ type: "entities", entities: known });
          return;
        }
        try {
          await source.call(message.domain, message.service, message.entityId, message.data);
          send({ type: "result", id: message.id, ok: true });
        } catch (error) {
          send({ type: "result", id: message.id, ok: false, error: error instanceof Error ? error.message : String(error) });
        }
      },
      onClose() {
        stop?.();
      },
    };
  }),
);

// The built web app (bun run build). In development Vite serves it instead and proxies here.
// The page is always revalidated, so every screen picks up a new build; its hashed assets can be kept.
app.use("/*", async (c, next) => {
  await next();
  if (!c.req.path.startsWith("/assets/") && !c.req.path.startsWith("/api/")) c.header("cache-control", "no-cache");
});
app.use("/*", serveStatic({ root: "./dist" }));

export default { port, fetch: app.fetch, websocket };

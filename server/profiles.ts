// Profiles: the people who use Hearth and the places its screens are in. Each person has
// their own layout (home face, standby, playlists). In a place a person either mirrors
// that layout or keeps a separate one. Some things belong to the home and are the same
// for everyone: where the weather is for, which thermostat or calendar the faces follow.
//
// A person may set a PIN. Unlocking with it gives the screen a key, and that person's
// layout is only read or changed with the key. Hearth has no accounts beyond this: being
// on the home's network is what lets a screen in at all.
import { createHmac, randomBytes, timingSafeEqual } from "node:crypto";
import { mkdir } from "node:fs/promises";
import { join } from "node:path";
import sharp from "sharp";
import { Layout } from "../shared/layout";

export interface Person {
  id: string;
  name: string;
  /** A character for their picture (an emoji), when one is chosen. */
  avatar?: string;
  /** When their photograph was last set; absent when there is none. */
  photo?: number;
  /** A hash of the PIN, when one is set. */
  pin?: string;
  /** Places where this person keeps a separate layout; anywhere else mirrors their own. */
  own: string[];
}
export interface Place {
  id: string;
  name: string;
}
interface Store {
  people: Person[];
  places: Place[];
  secret: string;
}

export function createProfiles(dir: string, baseLayoutPath: () => Promise<string>, writeBase: (layout: Layout) => Promise<void>) {
  const file = join(dir, "profiles.json");
  let store: Store | null = null;

  async function load(): Promise<Store> {
    if (store) return store;
    const kept = Bun.file(file);
    store = (await kept.exists()) ? ((await kept.json()) as Store) : { people: [], places: [], secret: randomBytes(32).toString("hex") };
    return store;
  }
  async function save() {
    await mkdir(dir, { recursive: true });
    await Bun.write(file, JSON.stringify(store, null, 2) + "\n");
  }
  const slug = (name: string, taken: string[]) => {
    const base = name.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "") || "profile";
    let id = base;
    for (let n = 2; taken.includes(id); n++) id = `${base}-${n}`;
    return id;
  };
  const keyFor = (s: Store, person: Person) => createHmac("sha256", s.secret).update(`${person.id}:${person.pin ?? ""}`).digest("hex");
  const same = (a: string, b: string) => a.length === b.length && timingSafeEqual(Buffer.from(a), Buffer.from(b));

  const base = async () => Layout.parse(await Bun.file(await baseLayoutPath()).json());
  const pathFor = (person: Person, place?: string) => join(dir, place && person.own.includes(place) ? `${person.id}@${place}.json` : `${person.id}.json`);

  /** Who is asking, from the request: null for the home's shared layout. Throws "locked". */
  async function who(headers: Headers): Promise<{ person: Person; place?: string } | null> {
    const s = await load();
    const person = s.people.find((p) => p.id === headers.get("x-hearth-profile"));
    if (!person) return null;
    if (person.pin && !same(headers.get("x-hearth-key") ?? "", keyFor(s, person))) throw new Error("locked");
    const place = s.places.find((p) => p.id === headers.get("x-hearth-place"))?.id;
    return { person, place };
  }

  /** Every layout there is, with whose it is: for finding playlists. */
  async function everyLayout(): Promise<{ owner: Person | null; layout: Layout }[]> {
    const s = await load();
    const all: { owner: Person | null; layout: Layout }[] = [{ owner: null, layout: await base() }];
    for (const person of s.people) {
      const kept = Bun.file(pathFor(person));
      if (await kept.exists()) {
        const parsed = Layout.safeParse(await kept.json());
        if (parsed.success) all.push({ owner: person, layout: parsed.data });
      }
    }
    return all;
  }

  return {
    who,
    async list() {
      const s = await load();
      return { people: s.people.map((p) => ({ id: p.id, name: p.name, locked: !!p.pin, own: p.own, avatar: p.avatar, photo: p.photo })), places: s.places };
    },
    async unlock(id: string, pin: string): Promise<string | null> {
      const s = await load();
      const person = s.people.find((p) => p.id === id);
      if (!person?.pin) return person ? "" : null;
      return (await Bun.password.verify(pin, person.pin)) ? keyFor(s, person) : null;
    },
    /** Changes to who and where. Changing a locked person needs their key. */
    async edit(action: any, headers: Headers): Promise<{ ok: boolean; error?: string; key?: string; id?: string }> {
      const s = await load();
      const person = s.people.find((p) => p.id === action.person);
      const allowed = (p: Person) => !p.pin || same(headers.get("x-hearth-key") ?? "", keyFor(s, p));
      switch (action.do) {
        case "add-person": {
          const name = String(action.name ?? "").trim();
          if (!name) return { ok: false, error: "A name is needed." };
          const id = slug(name, s.people.map((p) => p.id));
          s.people.push({ id, name, own: [] });
          await save();
          return { ok: true, id };
        }
        case "add-place": {
          const name = String(action.name ?? "").trim();
          if (!name) return { ok: false, error: "A name is needed." };
          const id = slug(name, s.places.map((p) => p.id));
          s.places.push({ id, name });
          await save();
          return { ok: true, id };
        }
        case "remove-place":
          s.places = s.places.filter((p) => p.id !== action.place);
          for (const p of s.people) p.own = p.own.filter((id) => id !== action.place);
          await save();
          return { ok: true };
        case "rename":
          if (!person || !allowed(person)) return { ok: false, error: "locked" };
          person.name = String(action.name ?? person.name).trim() || person.name;
          await save();
          return { ok: true };
        case "remove-person":
          if (!person || !allowed(person)) return { ok: false, error: "locked" };
          s.people = s.people.filter((p) => p.id !== person.id);
          await save();
          return { ok: true };
        case "set-avatar":
          // a character for their picture; choosing one puts any photograph away
          if (!person || !allowed(person)) return { ok: false, error: "locked" };
          person.avatar = String(action.avatar ?? "").slice(0, 24) || undefined;
          person.photo = undefined;
          await save();
          return { ok: true };
        case "set-pin": {
          if (!person || !allowed(person)) return { ok: false, error: "locked" };
          const pin = String(action.pin ?? "");
          if (pin && !/^\d{4,8}$/.test(pin)) return { ok: false, error: "A PIN is four to eight digits." };
          person.pin = pin ? await Bun.password.hash(pin) : undefined;
          await save();
          return { ok: true, key: pin ? keyFor(s, person) : "" };
        }
        case "place-mode": {
          // "own": this person keeps a separate layout in this place, starting as a copy of
          // their own. "mirror": the place shows their own layout again.
          if (!person || !allowed(person)) return { ok: false, error: "locked" };
          const place = String(action.place ?? "");
          if (!s.places.some((p) => p.id === place)) return { ok: false, error: "No such place." };
          if (action.mode === "own" && !person.own.includes(place)) {
            const mine = Bun.file(pathFor(person));
            const start = (await mine.exists()) ? await mine.json() : await base();
            person.own.push(place);
            await mkdir(dir, { recursive: true });
            const separate = Bun.file(pathFor(person, place));
            if (!(await separate.exists())) await Bun.write(separate, JSON.stringify(start, null, 2) + "\n");
          } else if (action.mode === "mirror") {
            person.own = person.own.filter((id) => id !== place);
          }
          await save();
          return { ok: true };
        }
      }
      return { ok: false, error: "Unknown change." };
    },

    /** Keep a photograph as a person's picture. It is cut square and made small. */
    async setPhoto(id: string, image: ArrayBuffer, headers: Headers): Promise<boolean> {
      const s = await load();
      const person = s.people.find((p) => p.id === id);
      if (!person || (person.pin && !same(headers.get("x-hearth-key") ?? "", keyFor(s, person)))) return false;
      try {
        await mkdir(dir, { recursive: true });
        await sharp(Buffer.from(image)).rotate().resize(320, 320, { fit: "cover" }).jpeg({ quality: 86 }).toFile(join(dir, `${person.id}.jpg`));
      } catch {
        return false;
      }
      person.photo = Date.now();
      await save();
      return true;
    },
    async photo(id: string): Promise<string | null> {
      const s = await load();
      const person = s.people.find((p) => p.id === id);
      return person?.photo ? join(dir, `${person.id}.jpg`) : null;
    },

    /** The layout a screen should show: the person's, with what belongs to the home laid
     *  over it and other people's shared playlists beside their own. */
    async read(asker: { person: Person; place?: string } | null): Promise<Layout> {
      const home = await base();
      if (!asker) return home;
      const kept = Bun.file(pathFor(asker.person, asker.place));
      const parsed = (await kept.exists()) ? Layout.safeParse(await kept.json()) : null;
      const mine: Layout = parsed?.success ? parsed.data : structuredClone(home);
      mine.weather = home.weather;
      mine.context = home.context;
      const own = mine.standby.playlists.filter((list) => !list.owner);
      const others = (await everyLayout())
        .filter((entry) => entry.owner?.id !== asker.person.id)
        .flatMap((entry) => entry.layout.standby.playlists.filter((list) => !list.owner && (list.shared || !entry.owner)).map((list) => ({ ...list, owner: entry.owner?.name ?? "Home" })));
      mine.standby.playlists = [...own, ...others.filter((list) => !own.some((o) => o.id === list.id))];
      return mine;
    },
    async write(asker: { person: Person; place?: string } | null, layout: Layout): Promise<void> {
      if (!asker) return writeBase(layout);
      // what belongs to the home goes to the home; the rest is this person's
      const home = await base();
      if (JSON.stringify([home.weather, home.context]) !== JSON.stringify([layout.weather, layout.context])) {
        await writeBase({ ...home, weather: layout.weather, context: layout.context });
      }
      const mine = { ...layout, standby: { ...layout.standby, playlists: layout.standby.playlists.filter((list) => !list.owner) } };
      await mkdir(dir, { recursive: true });
      await Bun.write(pathFor(asker.person, asker.place), JSON.stringify(mine, null, 2) + "\n");
    },
    /** A playlist by id, whoever made it. */
    async playlist(id: string) {
      for (const entry of await everyLayout()) {
        const found = entry.layout.standby.playlists.find((list) => list.id === id && !list.owner);
        if (found) return found;
      }
      return null;
    },
  };
}

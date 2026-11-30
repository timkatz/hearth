// Who is using this screen, and where it is. Kept on the screen itself, so each remembers
// its own answer; the layouts themselves are on the server.
export interface People {
  people: { id: string; name: string; locked: boolean; own: string[]; avatar?: string; photo?: number }[];
  places: { id: string; name: string }[];
}

const read = (key: string) => {
  try {
    return localStorage.getItem(key);
  } catch {
    return null;
  }
};
const keep = (key: string, value: string | null) => {
  try {
    if (value === null) localStorage.removeItem(key);
    else localStorage.setItem(key, value);
  } catch {
    /* private window: the choice lasts for this visit */
  }
};
// ?profile=ada&place=study chooses for this visit, for testing and for kiosk addresses.
const query = new URLSearchParams(location.search);

export const profile = $state({
  /** The person whose layout this screen shows; null is the home's shared one. */
  person: query.get("profile") ?? read("hearth.person"),
  place: query.get("place") ?? read("hearth.place"),
  /** Keys given for PINs entered on this screen, by person. */
  keys: JSON.parse(read("hearth.keys") ?? "{}") as Record<string, string>,
  /** Whether someone has answered "who is this?" on this screen. */
  asked: query.has("profile") || read("hearth.asked") === "yes",
  known: null as People | null,
  /** The picker is open. */
  choosing: false,
});

/** What every request to Hearth carries, so the server knows whose layout is meant. */
export function profileHeaders(): Record<string, string> {
  const headers: Record<string, string> = {};
  if (profile.person) headers["x-hearth-profile"] = profile.person;
  if (profile.place) headers["x-hearth-place"] = profile.place;
  if (profile.person && profile.keys[profile.person]) headers["x-hearth-key"] = profile.keys[profile.person]!;
  return headers;
}

// Every request this app makes to its own server goes out with those headers.
const plain = window.fetch.bind(window);
window.fetch = ((input: RequestInfo | URL, init?: RequestInit) => {
  const address = typeof input === "string" ? input : input instanceof URL ? input.href : input.url;
  if (!address.startsWith("/api/")) return plain(input, init);
  return plain(input, { ...init, headers: { ...profileHeaders(), ...(init?.headers as Record<string, string> | undefined) } });
}) as typeof window.fetch;

export async function loadPeople(): Promise<People | null> {
  profile.known = await fetch("/api/profiles").then((r) => (r.ok ? r.json() : null)).catch(() => null);
  // a person or place that no longer exists is forgotten
  if (profile.known && profile.person && !profile.known.people.some((p) => p.id === profile.person)) choose(null);
  if (profile.known && profile.place && !profile.known.places.some((p) => p.id === profile.place)) setPlace(null);
  return profile.known;
}

export function choose(person: string | null) {
  profile.person = person;
  profile.asked = true;
  keep("hearth.person", person);
  keep("hearth.asked", "yes");
}
export function setPlace(place: string | null) {
  profile.place = place;
  keep("hearth.place", place);
}

/** Try a PIN. True when it opened the profile. */
export async function unlock(person: string, pin: string): Promise<boolean> {
  const response = await fetch("/api/profiles/unlock", { method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify({ person, pin }) }).catch(() => null);
  if (!response?.ok) return false;
  rememberKey(person, (await response.json()).key);
  return true;
}
function rememberKey(person: string, key: string) {
  profile.keys = { ...profile.keys, [person]: key };
  if (!key) delete profile.keys[person];
  keep("hearth.keys", JSON.stringify(profile.keys));
}

/** Change who and where. Returns an error to show, or null. */
export async function editPeople(action: Record<string, unknown>): Promise<string | null> {
  const response = await fetch("/api/profiles", { method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify(action) }).catch(() => null);
  const result = await response?.json().catch(() => null);
  if (result?.ok && action.do === "set-pin" && typeof action.person === "string") rememberKey(action.person, result.key ?? "");
  await loadPeople();
  return result?.ok ? null : result?.error === "locked" ? "That profile is locked. Unlock it first." : (result?.error ?? "That didn't work.");
}

/** Characters a person can have for their picture, in sets. They are emoji: nothing here
 *  is taken from a film's or a comic's own artwork. A particular character can be had by
 *  uploading a picture of it. */
export const CHARACTER_SETS: { name: string; characters: string[] }[] = [
  { name: "Space", characters: ["🧑‍🚀", "👩‍🚀", "👨‍🚀", "👽", "🛸", "🚀", "🛰️", "🪐", "🌌", "☄️", "🌠", "🌙", "🪨", "🕷️", "🔭", "🧪"] },
  { name: "Heroes", characters: ["🦸", "🦸‍♀️", "🦸‍♂️", "🦹", "🦹‍♀️", "🥷", "🕷️", "🕸️", "🛡️", "🔨", "⚡️", "🏹", "🦇", "🐜", "🦝", "🌳", "🐆", "🧲", "💎", "🔥"] },
  { name: "Fantasy", characters: ["🧙", "🧙‍♀️", "🧝", "🧝‍♀️", "🧛", "🧜‍♀️", "🧚", "🐉", "🦄", "🧞", "🧟", "👑", "🗡️", "🏰", "🔮", "👻"] },
  { name: "Bricks and toys", characters: ["🧱", "🏗️", "🧸", "🪀", "🎲", "🧩", "🚂", "🏎️", "🚓", "🚒", "🚁", "⛵️", "🏴‍☠️", "🤠", "👷", "🧑‍🚒"] },
  { name: "Animals", characters: ["🦊", "🐼", "🦁", "🐯", "🐸", "🐙", "🐧", "🦉", "🐶", "🐱", "🐰", "🐻", "🐨", "🐵", "🦖", "🐳", "🦋", "🦈", "🐺", "🦥"] },
  { name: "Things", characters: ["🤖", "👾", "🎸", "⚽️", "🏀", "🎮", "🎨", "📚", "🍕", "🌈", "🌻", "⛰️", "🏄", "🎧", "🎹", "☕️"] },
];

/** Use a photograph as a person's picture. Returns an error to show, or null. */
export async function uploadPhoto(person: string, file: File): Promise<string | null> {
  const response = await fetch(`/api/profiles/photo/${encodeURIComponent(person)}`, { method: "PUT", headers: { "content-type": file.type || "application/octet-stream" }, body: file }).catch(() => null);
  await loadPeople();
  return response?.ok ? null : ((await response?.json().catch(() => null))?.error ?? "That picture couldn't be used.");
}

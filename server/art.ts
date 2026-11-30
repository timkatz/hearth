// Paintings for the Art standby face, from The Metropolitan Museum of Art's Open Access
// collection (public-domain works, free to use). Only artist names are sent to the museum.
import { keptImage } from "./artImages";
import { mkdir } from "node:fs/promises";
import { join } from "node:path";
import { cacheDir } from "./paths";

export interface Artwork {
  title: string;
  artist: string;
  date: string;
  image: string;
  link: string;
  /** Width over height, when the museum records the picture's size. */
  ratio?: number;
}

// `from` is the museum asked: The Met by default, or the Art Institute of Chicago ("chicago"),
// which holds open images of painters The Met does not publish.
export const COLLECTIONS: Record<string, { name: string; artists: string[]; perArtist: number; kinds: RegExp; from?: "chicago" }> = {
  vangogh: { name: "Van Gogh", artists: ["Vincent van Gogh"], perArtist: 14, kinds: /painting/i },
  renaissance: {
    name: "Renaissance",
    artists: ["Sandro Botticelli", "Raphael", "Titian", "Giovanni Bellini", "Bronzino", "Fra Filippo Lippi", "Paolo Veronese"],
    perArtist: 3,
    kinds: /painting/i,
  },
  impressionists: {
    name: "Impressionists",
    artists: ["Claude Monet", "Auguste Renoir", "Edgar Degas", "Paul Cézanne", "Camille Pissarro"],
    perArtist: 4,
    kinds: /painting/i, from: "chicago",
  },
  dutch: { name: "Dutch masters", artists: ["Johannes Vermeer", "Rembrandt", "Frans Hals", "Jacob van Ruisdael"], perArtist: 4, kinds: /painting/i },
  japan: { name: "Japanese prints", artists: ["Katsushika Hokusai", "Utagawa Hiroshige"], perArtist: 8, kinds: /print/i },
  monet: { name: "Monet", artists: ["Claude Monet"], perArtist: 14, kinds: /painting/i, from: "chicago" },
  cezanne: { name: "Cézanne", artists: ["Paul Cézanne"], perArtist: 12, kinds: /painting/i, from: "chicago" },
  degas: { name: "Degas", artists: ["Edgar Degas"], perArtist: 12, kinds: /painting|pastel/i, from: "chicago" },
  postimpressionists: {
    name: "Post-Impressionists",
    artists: ["Paul Gauguin", "Georges Seurat", "Henri de Toulouse-Lautrec", "Henri Rousseau"],
    perArtist: 4,
    kinds: /painting/i, from: "chicago",
  },
  turner: { name: "Turner and Constable", artists: ["Joseph Mallord William Turner", "John Constable"], perArtist: 6, kinds: /painting/i, from: "chicago" },
  american: {
    name: "American masters",
    artists: ["John Singer Sargent", "Winslow Homer", "Mary Cassatt", "James McNeill Whistler", "Thomas Cole", "Frederic Edwin Church", "Albert Bierstadt"],
    perArtist: 3,
    kinds: /painting/i, from: "chicago",
  },
  spanish: { name: "Spanish masters", artists: ["El Greco", "Francisco de Goya", "Diego Velázquez"], perArtist: 5, kinds: /painting/i, from: "chicago" },
};

const API = "https://collectionapi.metmuseum.org/public/collection/v1";
const CACHE_DIR = cacheDir;
const WEEK_MS = 7 * 24 * 3600 * 1000;
const CANDIDATES_PER_ARTIST = 60;
// The museum refuses clients that ask too fast, so requests go one at a time with a pause
// between them, and after a refusal nothing more is asked for an hour.
const PAUSE_MS = 350;
const COOL_OFF_MS = 3600 * 1000;
let refusedUntil = 0;

async function ask(url: string): Promise<any | null> {
  if (Date.now() < refusedUntil) return null;
  await new Promise((resolve) => setTimeout(resolve, PAUSE_MS));
  const response = await fetch(url).catch(() => null);
  if (response?.status === 403 || response?.status === 429) refusedUntil = Date.now() + COOL_OFF_MS;
  return response?.ok ? response.json().catch(() => null) : null;
}

async function worksBy(artist: string, limit: number, kinds: RegExp): Promise<Artwork[]> {
  // v1.1 of the search is paged; one page of candidates per artist is plenty.
  const found = await ask(
    `${API}.1/search?artistOrCulture=true&hasImages=true&isPublicDomain=true&limit=${CANDIDATES_PER_ARTIST}&q=${encodeURIComponent(artist)}`,
  );
  const ids: number[] = found?.objectIDs ?? [];
  const surname = artist.split(" ").at(-1)!.toLowerCase();
  const works: Artwork[] = [];
  for (const id of ids) {
    if (works.length >= limit) break;
    const o = await ask(`${API}/objects/${id}`);
    // The search matches loosely, so keep only this artist's own works of the right kind, with an image.
    if (!o?.primaryImageSmall || !String(o.artistDisplayName).toLowerCase().includes(surname)) continue;
    if (!kinds.test(`${o.classification} ${o.objectName}`)) continue;
    works.push({ title: o.title, artist: o.artistDisplayName, date: o.objectDate, image: o.primaryImage || o.primaryImageSmall, link: o.objectURL });
  }
  return works;
}

/** One artist's open paintings at the Art Institute of Chicago: a single request. */
async function chicagoWorksBy(artist: string, limit: number, kinds: RegExp): Promise<Artwork[]> {
  if (Date.now() < refusedUntil) return [];
  await new Promise((resolve) => setTimeout(resolve, PAUSE_MS));
  const fields = "id,title,artist_title,date_display,image_id,artwork_type_title,thumbnail";
  const response = await fetch(
    `https://api.artic.edu/api/v1/artworks/search?q=${encodeURIComponent(artist)}&query%5Bterm%5D%5Bis_public_domain%5D=true&fields=${fields}&limit=40`,
    { headers: { "AIC-User-Agent": "hearth-home-dashboard" } },
  ).catch(() => null);
  if (response?.status === 403 || response?.status === 429) refusedUntil = Date.now() + COOL_OFF_MS;
  const found: any[] = response?.ok ? ((await response.json().catch(() => null))?.data ?? []) : [];
  // Every word of the name must be in the museum's, accents aside ("Hilaire Germain Edgar
  // Degas" is Edgar Degas; Théodore Rousseau is not Henri), and it must be the artist's own hand.
  const fold = (text: string) => text.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
  const words = fold(artist).split(/[\s-]+/);
  const theirs = (name: string) => words.every((word) => fold(name).includes(word)) && !/style of|follower|after |imitator|workshop/i.test(name);
  return found
    .filter((o) => o.image_id && theirs(String(o.artist_title)) && kinds.test(String(o.artwork_type_title)))
    .slice(0, limit)
    .map((o) => ({
      title: o.title,
      artist: o.artist_title,
      date: o.date_display ?? "",
      image: `https://www.artic.edu/iiif/2/${o.image_id}/full/1686,/0/default.jpg`,
      link: `https://www.artic.edu/artworks/${o.id}`,
      ratio: o.thumbnail?.width > 0 && o.thumbnail?.height > 0 ? Math.round((o.thumbnail.width / o.thumbnail.height) * 100) / 100 : undefined,
    }));
}

const loaded = new Map<string, Artwork[]>();

/** The works in a collection. Fetched from the museum once, then kept on disk for a week. */
export async function artworks(collectionId: string): Promise<Artwork[]> {
  const collection = COLLECTIONS[collectionId];
  if (!collection) return [];
  const cached = loaded.get(collectionId);
  if (cached) return cached;

  const file = Bun.file(join(CACHE_DIR, `art-v3-${collectionId}.json`));
  if ((await file.exists()) && Date.now() - file.lastModified < WEEK_MS) {
    const works = (await file.json()) as Artwork[];
    loaded.set(collectionId, works);
    return works;
  }

  // One load of a collection at a time, however many screens ask for it.
  const pending = loading.get(collectionId) ?? gather(collectionId);
  loading.set(collectionId, pending);
  const settled = pending.finally(() => loading.delete(collectionId));
  // Asking a museum afresh can take minutes. If an older answer is on disk (last week's, or
  // one from before works carried their proportions), show that meanwhile.
  for (const name of [`art-v3-${collectionId}.json`, `art-v2-${collectionId}.json`, `art-${collectionId}.json`]) {
    const older = Bun.file(join(CACHE_DIR, name));
    if (await older.exists()) {
      settled.catch(() => {});
      return (await older.json()) as Artwork[];
    }
  }
  return settled;
}

const loading = new Map<string, Promise<Artwork[]>>();

async function gather(collectionId: string): Promise<Artwork[]> {
  const collection = COLLECTIONS[collectionId]!;
  const file = Bun.file(join(CACHE_DIR, `art-v3-${collectionId}.json`));
  const works: Artwork[] = [];
  const find = collection.from === "chicago" ? chicagoWorksBy : worksBy;
  for (const artist of collection.artists) works.push(...(await find(artist, collection.perArtist, collection.kinds)));
  // Bring each picture in now, so it is ready when its turn comes, and take its proportions
  // from the picture itself: the museums' recorded sizes are sometimes of the frame.
  for (const work of works) {
    const kept = await keptImage(work.image);
    if (kept) work.ratio = Math.round((kept.width / kept.height) * 100) / 100;
    await new Promise((resolve) => setTimeout(resolve, PAUSE_MS));
  }
  // Only a complete answer is kept; a refused or partial one is tried again later.
  if (works.length && Date.now() >= refusedUntil) {
    await mkdir(CACHE_DIR, { recursive: true });
    await Bun.write(file, JSON.stringify(works));
    loaded.set(collectionId, works);
  }
  return works;
}

/** A collection as far as it is known right now, without waiting on a museum: what is in
 *  memory or on disk, with a fresh gathering started behind it if there is nothing. */
export async function artworksNow(collectionId: string): Promise<Artwork[]> {
  if (!COLLECTIONS[collectionId]) return [];
  const cached = loaded.get(collectionId);
  if (cached) return cached;
  for (const name of [`art-v3-${collectionId}.json`, `art-v2-${collectionId}.json`, `art-${collectionId}.json`]) {
    const file = Bun.file(join(CACHE_DIR, name));
    if (await file.exists()) {
      if (!name.includes("-v3-")) void artworks(collectionId).catch(() => {});
      return (await file.json()) as Artwork[];
    }
  }
  void artworks(collectionId).catch(() => {});
  return [];
}

/** Every painting Hearth has, across the collections, each once. */
export async function everything(): Promise<Artwork[]> {
  const seen = new Set<string>();
  const all: Artwork[] = [];
  for (const id of Object.keys(COLLECTIONS)) {
    for (const work of await artworksNow(id)) {
      if (seen.has(work.image)) continue;
      seen.add(work.image);
      all.push(work);
    }
  }
  return all;
}

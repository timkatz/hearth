// Paintings for the Art standby face, from The Metropolitan Museum of Art's Open Access
// collection (public-domain works, free to use). Only artist names are sent to the museum.
import { mkdir } from "node:fs/promises";
import { join } from "node:path";
import { cacheDir } from "./paths";

export interface Artwork {
  title: string;
  artist: string;
  date: string;
  image: string;
  link: string;
}

export const COLLECTIONS: Record<string, { name: string; artists: string[]; perArtist: number; kinds: RegExp }> = {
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
    kinds: /painting/i,
  },
  dutch: { name: "Dutch masters", artists: ["Johannes Vermeer", "Rembrandt", "Frans Hals", "Jacob van Ruisdael"], perArtist: 4, kinds: /painting/i },
  japan: { name: "Japanese prints", artists: ["Katsushika Hokusai", "Utagawa Hiroshige"], perArtist: 8, kinds: /print/i },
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
    works.push({ title: o.title, artist: o.artistDisplayName, date: o.objectDate, image: o.primaryImageSmall, link: o.objectURL });
  }
  return works;
}

const loaded = new Map<string, Artwork[]>();

/** The works in a collection. Fetched from the museum once, then kept on disk for a week. */
export async function artworks(collectionId: string): Promise<Artwork[]> {
  const collection = COLLECTIONS[collectionId];
  if (!collection) return [];
  const cached = loaded.get(collectionId);
  if (cached) return cached;

  const file = Bun.file(join(CACHE_DIR, `art-${collectionId}.json`));
  if ((await file.exists()) && Date.now() - file.lastModified < WEEK_MS) {
    const works = (await file.json()) as Artwork[];
    loaded.set(collectionId, works);
    return works;
  }

  // One load of a collection at a time, however many screens ask for it.
  const pending = loading.get(collectionId) ?? gather(collectionId);
  loading.set(collectionId, pending);
  return pending.finally(() => loading.delete(collectionId));
}

const loading = new Map<string, Promise<Artwork[]>>();

async function gather(collectionId: string): Promise<Artwork[]> {
  const collection = COLLECTIONS[collectionId]!;
  const file = Bun.file(join(CACHE_DIR, `art-${collectionId}.json`));
  const works: Artwork[] = [];
  for (const artist of collection.artists) works.push(...(await worksBy(artist, collection.perArtist, collection.kinds)));
  // Only a complete answer is kept; a refused or partial one is tried again later.
  if (works.length && Date.now() >= refusedUntil) {
    await mkdir(CACHE_DIR, { recursive: true });
    await Bun.write(file, JSON.stringify(works));
    loaded.set(collectionId, works);
  }
  return works;
}

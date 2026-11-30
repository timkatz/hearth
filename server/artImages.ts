// Paintings as Hearth keeps them: fetched once from a museum's own image host, brought down
// to a size a television can use, and kept on disk. The museums' originals run to many
// megabytes; their small versions look soft on a large screen.
import { mkdir } from "node:fs/promises";
import { join } from "node:path";
import sharp from "sharp";
import { cacheDir } from "./paths";

const HOSTS = ["images.metmuseum.org", "www.artic.edu"];
const DIR = join(cacheDir, "art-images");
const WIDEST = 2560; // enough for a 4K screen with a mat round the picture

export interface KeptImage {
  file: string;
  width: number;
  height: number;
}

const fetching = new Map<string, Promise<KeptImage | null>>();

/** The kept copy of a museum image, fetching it first if need be. Null if it can't be had. */
export function keptImage(address: string, widest = WIDEST): Promise<KeptImage | null> {
  let url: URL;
  try {
    url = new URL(address);
  } catch {
    return Promise.resolve(null);
  }
  if (url.protocol !== "https:" || !HOSTS.includes(url.hostname)) return Promise.resolve(null);
  const key = `${widest} ${url.href}`;
  const pending = fetching.get(key) ?? keep(url, widest).finally(() => fetching.delete(key));
  fetching.set(key, pending);
  return pending;
}

async function keep(url: URL, widest: number): Promise<KeptImage | null> {
  // a smaller copy (for a page of thumbnails) is made from the kept one, not fetched again
  const file = join(DIR, `v2-${Bun.hash(url.href).toString(36)}${widest === WIDEST ? "" : `-${widest}`}.jpg`);
  try {
    if (!(await Bun.file(file).exists())) {
      let source: Buffer | string;
      if (widest === WIDEST) {
        const response = await fetch(url, { signal: AbortSignal.timeout(60_000) }).catch(() => null);
        if (!response?.ok) return null;
        source = Buffer.from(await response.arrayBuffer());
      } else {
        const full = await keptImage(url.href);
        if (!full) return null;
        source = full.file;
      }
      await mkdir(DIR, { recursive: true });
      await sharp(source)
        .rotate() // as the photograph says it should be turned
        .resize({ width: widest, height: widest, fit: "inside", withoutEnlargement: true })
        .jpeg({ quality: 88 })
        .toFile(file);
    }
    const { width, height } = await sharp(file).metadata();
    return width && height ? { file, width, height } : null;
  } catch {
    return null;
  }
}

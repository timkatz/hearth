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
export function keptImage(address: string): Promise<KeptImage | null> {
  let url: URL;
  try {
    url = new URL(address);
  } catch {
    return Promise.resolve(null);
  }
  if (url.protocol !== "https:" || !HOSTS.includes(url.hostname)) return Promise.resolve(null);
  const pending = fetching.get(url.href) ?? keep(url).finally(() => fetching.delete(url.href));
  fetching.set(url.href, pending);
  return pending;
}

async function keep(url: URL): Promise<KeptImage | null> {
  const file = join(DIR, `v2-${Bun.hash(url.href).toString(36)}.jpg`);
  try {
    if (!(await Bun.file(file).exists())) {
      const response = await fetch(url, { signal: AbortSignal.timeout(60_000) }).catch(() => null);
      if (!response?.ok) return null;
      await mkdir(DIR, { recursive: true });
      await sharp(Buffer.from(await response.arrayBuffer()))
        .rotate() // as the photograph says it should be turned
        .resize({ width: WIDEST, height: WIDEST, fit: "inside", withoutEnlargement: true })
        .jpeg({ quality: 88 })
        .toFile(file);
    }
    const { width, height } = await sharp(file).metadata();
    return width && height ? { file, width, height } : null;
  } catch {
    return null;
  }
}

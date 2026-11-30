// Museum photographs often include the painting's own frame, or a dark border round the
// canvas. Hung inside our frame and mat that reads as a second frame, so it is trimmed.
//
// From each edge, lines are dropped while they look like border rather than picture: nearly
// one flat tone, and clearly darker (or lighter) than the picture inside. A cap keeps a
// painting that simply has a dark edge from being eaten into.

import { SvelteSet } from "svelte/reactivity";

const SAMPLE = 160; // examine the picture at this many pixels across
const MAX_TRIM = 0.12; // never take more than this share from one side
const FLAT = 22; // a border line varies less than this
const DIFFERENT = 34; // and differs from the picture's own tone by more than this

export interface Trim {
  left: number;
  top: number;
  right: number;
  bottom: number;
}

/** How much of each side is border, as a share of the picture's width or height. */
export function findBorder(pixels: Uint8ClampedArray, width: number, height: number): Trim {
  const luma = (x: number, y: number) => {
    const i = (y * width + x) * 4;
    return 0.299 * pixels[i]! + 0.587 * pixels[i + 1]! + 0.114 * pixels[i + 2]!;
  };
  // the picture's own tone, from its middle
  let inner = 0;
  let count = 0;
  for (let y = Math.floor(height * 0.3); y < height * 0.7; y += 2) {
    for (let x = Math.floor(width * 0.3); x < width * 0.7; x += 2) {
      inner += luma(x, y);
      count++;
    }
  }
  inner /= Math.max(1, count);

  const isBorder = (values: number[]) => {
    const mean = values.reduce((a, b) => a + b, 0) / values.length;
    const spread = Math.sqrt(values.reduce((a, b) => a + (b - mean) ** 2, 0) / values.length);
    return spread < FLAT && Math.abs(mean - inner) > DIFFERENT;
  };
  const column = (x: number) => Array.from({ length: height }, (_, y) => luma(x, y));
  const row = (y: number) => Array.from({ length: width }, (_, x) => luma(x, y));
  const run = (length: number, line: (i: number) => number[]) => {
    let i = 0;
    while (i < length * MAX_TRIM && isBorder(line(i))) i++;
    return i;
  };
  const left = run(width, column);
  const right = run(width, (i) => column(width - 1 - i));
  const top = run(height, row);
  const bottom = run(height, (i) => row(height - 1 - i));
  // a hair more than was found, so no sliver of border is left behind
  const pad = (n: number, length: number) => (n ? (n + 1) / length : 0);
  return { left: pad(left, width), right: pad(right, width), top: pad(top, height), bottom: pad(bottom, height) };
}

/**
 * Whether this is a studio photograph rather than the painting alone: conservators shoot a
 * work on its easel beside a grey calibration card. The card is a strip of neutral greys
 * stepping steadily from dark to light, which a painting does not contain; it is looked
 * for along each edge. Such a photograph cannot be cropped into a picture, so it is left out.
 */
export function hasGreyCard(pixels: Uint8ClampedArray, width: number, height: number): boolean {
  const at = (x: number, y: number) => {
    const i = (y * width + x) * 4;
    const r = pixels[i]!, g = pixels[i + 1]!, b = pixels[i + 2]!;
    return { tone: 0.299 * r + 0.587 * g + 0.114 * b, grey: Math.max(r, g, b) - Math.min(r, g, b) < 18 };
  };
  // a long run of grey that only ever gets lighter (or only darker), across a wide range
  const ramp = (length: number, point: (i: number) => { tone: number; grey: boolean }) => {
    for (const way of [1, -1]) {
      let start = 0, low = 255, high = 0, last = 0;
      for (let i = 0; i < length; i++) {
        const p = point(i);
        if (!p.grey || (i > start && (p.tone - last) * way < -6)) {
          start = i + (p.grey ? 0 : 1);
          low = 255;
          high = 0;
        }
        if (p.grey) {
          low = Math.min(low, p.tone);
          high = Math.max(high, p.tone);
          last = p.tone;
          if (i - start + 1 >= length * 0.35 && high - low >= 100) return true;
        }
      }
    }
    return false;
  };
  let rows = 0, columns = 0;
  for (let y = 0; y < height; y++) {
    if (y >= height * 0.25 && y < height * 0.75) continue;
    if (ramp(width, (x) => at(x, y))) rows++;
  }
  for (let x = 0; x < width; x++) {
    if (x >= width * 0.25 && x < width * 0.75) continue;
    if (ramp(height, (y) => at(x, y))) columns++;
  }
  return rows >= 3 || columns >= 3;
}

/** Pictures found to be studio photographs; the Art face passes over them. */
export const rejected = new SvelteSet<string>();

const done = new Map<string, Promise<string>>();

/** An address for the painting with any photographed frame cut away. Falls back to the original. */
export function trimmed(address: string): Promise<string> {
  let result = done.get(address);
  if (!result) {
    result = cut(address).catch(() => address);
    done.set(address, result);
  }
  return result;
}

async function cut(address: string): Promise<string> {
  const source = `/api/art/image?u=${encodeURIComponent(address)}`;
  const picture = new Image();
  picture.src = source;
  await picture.decode();
  const scale = SAMPLE / picture.naturalWidth;
  const width = SAMPLE;
  const height = Math.max(1, Math.round(picture.naturalHeight * scale));
  const sample = document.createElement("canvas");
  sample.width = width;
  sample.height = height;
  const context = sample.getContext("2d", { willReadFrequently: true });
  if (!context) return source;
  context.drawImage(picture, 0, 0, width, height);
  const data = context.getImageData(0, 0, width, height).data;
  if (hasGreyCard(data, width, height)) rejected.add(address);
  const trim = findBorder(data, width, height);
  if (!trim.left && !trim.right && !trim.top && !trim.bottom) return source;

  const x = trim.left * picture.naturalWidth;
  const y = trim.top * picture.naturalHeight;
  const w = picture.naturalWidth * (1 - trim.left - trim.right);
  const h = picture.naturalHeight * (1 - trim.top - trim.bottom);
  const output = document.createElement("canvas");
  output.width = Math.round(w);
  output.height = Math.round(h);
  output.getContext("2d")?.drawImage(picture, x, y, w, h, 0, 0, output.width, output.height);
  const blob = await new Promise<Blob | null>((resolve) => output.toBlob(resolve, "image/jpeg", 0.92));
  return blob ? URL.createObjectURL(blob) : source;
}

// Museum photographs often include the painting's own frame, or a dark border round the
// canvas. Hung inside our frame and mat that reads as a second frame, so it is trimmed.
//
// From each edge, lines are dropped while they look like border rather than picture: nearly
// one flat tone, and clearly darker (or lighter) than the picture inside. A cap keeps a
// painting that simply has a dark edge from being eaten into.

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
  const trim = findBorder(context.getImageData(0, 0, width, height).data, width, height);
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

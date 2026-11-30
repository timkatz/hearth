import { expect, test } from "bun:test";
import { findBorder, hasGreyCard } from "./trim";

/** A picture of mid-toned noise with a flat border of the given tone and widths. */
function picture(width: number, height: number, border: { left: number; top: number; right: number; bottom: number }, tone: number) {
  const pixels = new Uint8ClampedArray(width * height * 4);
  for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
      const inside = x >= border.left && x < width - border.right && y >= border.top && y < height - border.bottom;
      const value = inside ? 90 + ((x * 37 + y * 91) % 120) : tone;
      const i = (y * width + x) * 4;
      pixels[i] = pixels[i + 1] = pixels[i + 2] = value;
      pixels[i + 3] = 255;
    }
  }
  return pixels;
}

test("finds a dark frame photographed round a painting", () => {
  const trim = findBorder(picture(160, 120, { left: 6, top: 5, right: 6, bottom: 7 }, 8), 160, 120);
  expect(trim.left).toBeCloseTo(7 / 160, 3);
  expect(trim.top).toBeCloseTo(6 / 120, 3);
  expect(trim.right).toBeCloseTo(7 / 160, 3);
  expect(trim.bottom).toBeCloseTo(8 / 120, 3);
});

test("finds a pale border too", () => {
  const trim = findBorder(picture(160, 120, { left: 4, top: 4, right: 4, bottom: 4 }, 250), 160, 120);
  expect(trim.left).toBeGreaterThan(0);
  expect(trim.bottom).toBeGreaterThan(0);
});

test("leaves a painting with no border alone", () => {
  expect(findBorder(picture(160, 120, { left: 0, top: 0, right: 0, bottom: 0 }, 0), 160, 120)).toEqual({ left: 0, top: 0, right: 0, bottom: 0 });
});

test("never takes more than its cap from a side", () => {
  const trim = findBorder(picture(160, 120, { left: 60, top: 0, right: 0, bottom: 0 }, 8), 160, 120);
  expect(trim.left).toBeLessThanOrEqual(0.14);
});

test("knows a studio photograph by its grey calibration card", () => {
  const width = 160, height = 200;
  const pixels = picture(width, height, { left: 0, top: 0, right: 0, bottom: 0 }, 0);
  // make the picture colored, so only the card is grey
  for (let i = 0; i < pixels.length; i += 4) pixels[i] = Math.min(255, pixels[i]! + 60);
  expect(hasGreyCard(pixels, width, height)).toBe(false);
  // a card along the bottom: twelve grey steps, dark to light
  for (let y = 180; y < 192; y++) {
    for (let x = 20; x < 140; x++) {
      const i = (y * width + x) * 4;
      pixels[i] = pixels[i + 1] = pixels[i + 2] = 20 + Math.floor((x - 20) / 10) * 20;
    }
  }
  expect(hasGreyCard(pixels, width, height)).toBe(true);
});

test("does not mistake a grey picture for a card", () => {
  expect(hasGreyCard(picture(160, 120, { left: 6, top: 5, right: 6, bottom: 7 }, 8), 160, 120)).toBe(false);
});

// The colors and patterns a face can be drawn in. Any color goes with any pattern.
export interface Tint {
  id: string;
  name: string;
  deep: string;
  light: string;
  /** Text color on a lit (white) tile. */
  ink: string;
}

export const TINTS: Tint[] = [
  { id: "periwinkle", name: "Periwinkle", deep: "#4a46d2", light: "#8286f4", ink: "#2a278f" },
  { id: "indigo", name: "Indigo", deep: "#2f2a9c", light: "#6366f1", ink: "#211d73" },
  { id: "sky", name: "Sky", deep: "#1f6fc9", light: "#62b0f0", ink: "#114480" },
  { id: "teal", name: "Teal", deep: "#17746d", light: "#45ada0", ink: "#0e4d48" },
  { id: "forest", name: "Forest", deep: "#2d7a4b", light: "#6cbb85", ink: "#17472b" },
  { id: "amber", name: "Amber", deep: "#b8650a", light: "#e7a03c", ink: "#6e3f04" },
  { id: "coral", name: "Coral", deep: "#cf4f3f", light: "#f2907c", ink: "#7c261b" },
  { id: "rose", name: "Rose", deep: "#b83f66", light: "#e88aa4", ink: "#771b3a" },
  { id: "plum", name: "Plum", deep: "#7a3aa8", light: "#b684dd", ink: "#45206a" },
  { id: "sand", name: "Sand", deep: "#8a7253", light: "#bfa682", ink: "#57472f" },
  { id: "graphite", name: "Graphite", deep: "#26272f", light: "#4b4e5c", ink: "#1c1c1e" },
  { id: "midnight", name: "Midnight", deep: "#0c1438", light: "#2f4aa0", ink: "#0b1230" },
];

export const PATTERNS: { id: string; name: string }[] = [
  { id: "silk", name: "Silk" },
  { id: "aurora", name: "Aurora" },
  { id: "folds", name: "Folds" },
  { id: "waves", name: "Strands" },
  { id: "contours", name: "Contours" },
  { id: "orbs", name: "Orbs" },
  { id: "dusk", name: "Dusk" },
  { id: "prism", name: "Prism" },
  { id: "mesh", name: "Mesh" },
  { id: "glow", name: "Glow" },
  { id: "dots", name: "Dots" },
  { id: "carbon", name: "Carbon" },
  { id: "plain", name: "Plain" },
];

export function tintById(id: string | undefined): Tint {
  return TINTS.find((t) => t.id === id) ?? TINTS[0]!;
}

export function patternById(id: string | undefined): string {
  return PATTERNS.some((p) => p.id === id) ? id! : "folds";
}

/** The CSS variables that put an element and everything inside it in one color. */
export function tintStyle(tint: Tint): string {
  return `--tint-deep:${tint.deep};--tint-light:${tint.light};--tint-ink:${tint.ink}`;
}

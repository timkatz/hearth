// Typefaces a standby face can be set in.
export interface FaceFont {
  id: string;
  name: string;
  stack: string;
}

// Bundled, so they look the same on an iPad, a Fire tablet and a browser, and chosen to be
// plainly different from one another and from the faces' own type.
export const FACE_FONTS: FaceFont[] = [
  { id: "soft", name: "Soft", stack: '"Fredoka Variable", "Nunito Variable", sans-serif' },
  { id: "serif", name: "Serif", stack: '"Fraunces Variable", Georgia, serif' },
  { id: "slab", name: "Slab", stack: '"Roboto Slab Variable", Rockwell, serif' },
  { id: "mono", name: "Mono", stack: '"JetBrains Mono Variable", ui-monospace, Menlo, monospace' },
  { id: "narrow", name: "Narrow", stack: '"Oswald Variable", "Arial Narrow", sans-serif' },
];

/** CSS that sets a face in the chosen typeface; empty when the face keeps its own. */
export function fontStyle(id: string | undefined): string {
  const font = FACE_FONTS.find((f) => f.id === id);
  return font ? `--font:${font.stack};--font-rounded:${font.stack};font-family:${font.stack}` : "";
}

// Typefaces a standby face can be set in. Each is a stack, so every device has something close.
export interface FaceFont {
  id: string;
  name: string;
  stack: string;
}

export const FACE_FONTS: FaceFont[] = [
  { id: "rounded", name: "Rounded", stack: 'ui-rounded, "SF Pro Rounded", "Nunito Variable", system-ui, sans-serif' },
  { id: "clean", name: "Clean", stack: '-apple-system, BlinkMacSystemFont, "SF Pro Display", "Inter Variable", system-ui, sans-serif' },
  { id: "serif", name: "Serif", stack: 'ui-serif, "New York", "Iowan Old Style", Georgia, "Noto Serif", serif' },
  { id: "mono", name: "Mono", stack: 'ui-monospace, "SF Mono", Menlo, "Roboto Mono", monospace' },
  { id: "condensed", name: "Narrow", stack: '"SF Compact Display", "Avenir Next Condensed", "Roboto Condensed", "Arial Narrow", sans-serif' },
];

/** CSS that sets a face in the chosen typeface; empty when the face keeps its own. */
export function fontStyle(id: string | undefined): string {
  const font = FACE_FONTS.find((f) => f.id === id);
  return font ? `--font:${font.stack};--font-rounded:${font.stack};font-family:${font.stack}` : "";
}

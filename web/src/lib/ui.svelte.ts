// Screen-level state any component may change.
export type Sheet =
  | { kind: "wallpaper" }
  | { kind: "add" }
  | { kind: "widget"; id: string }
  | { kind: "standby"; face?: string }
  | { kind: "settings" }
  | null;

// These can be set from the address, to open the app straight into a given state:
// ?standby, ?edit, ?gallery, ?sheet=wallpaper | add | standby | standby:<face id> | widget:<id>
const query = new URLSearchParams(location.search);

function sheetFromAddress(): Sheet {
  const asked = query.get("sheet");
  if (asked?.startsWith("standby:")) return { kind: "standby", face: asked.slice(8) };
  if (asked?.startsWith("widget:")) return { kind: "widget", id: asked.slice(7) };
  if (asked === "wallpaper" || asked === "add" || asked === "standby" || asked === "settings") return { kind: asked };
  return null;
}

export const ui = $state({
  /** The standby clock is showing. */
  standby: query.has("standby"),
  /** The home face is being rearranged. */
  edit: query.has("edit"),
  /** The standby face gallery is open. */
  gallery: query.has("gallery"),
  sheet: sheetFromAddress() as Sheet,
  /** The widget whose detail card is open (?detail=<widget id>). */
  detail: query.get("detail") as string | null,
  /** How many rows the tiles on the home face fill, as the browser placed them. */
  rowsNeeded: 0,
});

// The layout this screen is showing, loaded from the server and saved back when it changes.
import { clockStyle } from "./format";
import { entityIds, type Layout, type Widget } from "../../../shared/layout";
import { home } from "./home.svelte";
import { patternById, tintById } from "./wallpapers";

export const board = $state<{ layout: Layout | null; error: string | null }>({ layout: null, error: null });

export async function loadBoard() {
  try {
    const response = await fetch("/api/layout");
    if (!response.ok) throw new Error(`The server answered ${response.status}`);
    board.layout = await response.json();
    clockStyle.hour24 = !!board.layout?.clock24;
    home.subscribe(entityIds(board.layout!));
  } catch (error) {
    board.error = error instanceof Error ? error.message : String(error);
  }
}

export async function saveBoard() {
  if (!board.layout) return;
  home.subscribe(entityIds(board.layout)); // a new or changed widget may need an entity we weren't following
  await fetch("/api/layout", {
    method: "PUT",
    headers: { "content-type": "application/json" },
    body: JSON.stringify($state.snapshot(board.layout)),
  }).catch(() => {}); // the change still applies on this screen; it just isn't saved
}

// ?tint=coral&pattern=dunes shows a face in another wallpaper for this visit, without saving.
const query = new URLSearchParams(location.search);

/** The color and pattern the first face is drawn in. */
export function look() {
  const face = board.layout?.faces[0];
  return {
    tint: tintById(query.get("tint") ?? face?.tint),
    pattern: patternById(query.get("pattern") ?? face?.pattern),
  };
}

/** Standby's color: its own if one was chosen, otherwise the home face's. */
export function standbyTint() {
  return tintById(query.get("tint") ?? board.layout?.standby.tint ?? board.layout?.faces[0]?.tint);
}

/** One standby face's choices, each falling back to the standby-wide setting. */
export function faceLook(id: string) {
  const standby = board.layout?.standby;
  const own = standby?.faces?.[id] ?? {};
  return {
    own,
    tint: tintById(query.get("tint") ?? own.tint ?? standby?.tint ?? board.layout?.faces[0]?.tint),
    font: query.get("font") ?? own.font,
    hide: own.hide ?? standby?.hide ?? [],
    art: own.art ?? standby?.art ?? "vangogh",
    slots: own.slots,
    options: own.options ?? {},
    /** A color was chosen for standby, here or for all faces, rather than left to follow Home. */
    tinted: !!(query.get("tint") ?? own.tint ?? standby?.tint),
  };
}

export function setFaceOption(id: string, change: { tint?: string | null; font?: string | null; hide?: string[]; art?: string; slots?: string[]; options?: Record<string, string> }) {
  const standby = board.layout?.standby;
  if (!standby) return;
  const next: Record<string, unknown> = { ...(standby.faces?.[id] ?? {}), ...change };
  for (const key of Object.keys(next)) if (next[key] === null || next[key] === undefined) delete next[key];
  standby.faces = { ...(standby.faces ?? {}), [id]: next };
  void saveBoard();
}

/** Replace the playlists of paintings. They are kept with the layout, so every screen has them. */
export function setPlaylists(playlists: Layout["standby"]["playlists"]) {
  if (!board.layout) return;
  board.layout.standby.playlists = playlists;
  void saveBoard();
}

export function setWallpaper(change: { tint?: string; pattern?: string }) {
  const face = board.layout?.faces[0];
  if (!face) return;
  if (change.tint) face.tint = change.tint;
  if (change.pattern) face.pattern = change.pattern;
  void saveBoard();
}

// ---- widgets on the first face ----

const widgets = () => board.layout?.faces[0]?.widgets ?? [];

export function widgetById(id: string): Widget | undefined {
  return widgets().find((w) => w.id === id);
}

export function updateWidget(id: string, change: Partial<Pick<Widget, "entity" | "name" | "w" | "h" | "style">>) {
  const widget = widgetById(id);
  if (!widget) return;
  Object.assign(widget, change);
  void saveBoard();
}

/** Kept for the clock tile, which changes its own style when held. */
export function setWidgetStyle(id: string, style: string) {
  updateWidget(id, { style });
}

export function removeWidget(id: string) {
  const list = widgets();
  const index = list.findIndex((w) => w.id === id);
  if (index < 0) return;
  list.splice(index, 1);
  void saveBoard();
}

/** Put a widget at a given place in the order, without saving (used while dragging). */
export function placeWidget(id: string, index: number) {
  const list = widgets();
  const from = list.findIndex((w) => w.id === id);
  if (from < 0 || from === index || index < 0 || index >= list.length) return;
  const [widget] = list.splice(from, 1);
  list.splice(index, 0, widget!);
}

/** Move a widget one place earlier (-1) or later (+1) in the order the grid fills. */
export function moveWidget(id: string, by: -1 | 1) {
  const list = widgets();
  const from = list.findIndex((w) => w.id === id);
  const to = from + by;
  if (from < 0 || to < 0 || to >= list.length) return;
  const [widget] = list.splice(from, 1);
  list.splice(to, 0, widget!);
  void saveBoard();
}

export function addWidget(type: Widget["type"], size: { w: number; h: number }, entity?: string): string {
  const id = `${type}-${Date.now().toString(36)}`;
  widgets().push({ id, type, col: 1, row: 1, ...size, entity });
  void saveBoard();
  return id;
}

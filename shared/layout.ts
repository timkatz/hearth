// What a device shows: faces made of widgets on a grid, plus its standby settings.
import { z } from "zod";

export const Widget = z.object({
  id: z.string(),
  type: z.enum(["clock", "light", "lock", "cover", "climate", "fan", "vacuum", "energy", "scene", "scenes", "media", "camera", "calendar", "list", "assist", "weather", "remote"]),
  col: z.number().int().min(1),
  row: z.number().int().min(1),
  w: z.number().int().min(1).default(1),
  h: z.number().int().min(1).default(1),
  entity: z.string().optional(),
  entities: z.array(z.string()).optional(),
  // What to call it on screen, when the entity's own name won't do.
  name: z.string().optional(),
  // A widget's chosen look where it has more than one, such as the clock's.
  style: z.string().optional(),
});
export type Widget = z.infer<typeof Widget>;

export const Face = z.object({
  id: z.string(),
  name: z.string(),
  // The single color family the whole face is drawn in.
  tint: z.string().default("periwinkle"),
  // The wallpaper pattern drawn in that color.
  pattern: z.string().default("folds"),
  columns: z.number().int().min(1),
  rows: z.number().int().min(1),
  // How the tiles' glass looks: clear, standard, frosted or dark.
  glass: z.enum(["clear", "standard", "frosted", "dark"]).default("standard"),
  widgets: z.array(Widget),
});
export type Face = z.infer<typeof Face>;

// Entities that header chips and standby faces read, wherever they appear.
export const Context = z.object({
  weather: z.string().optional(),
  sun: z.string().optional(),
  calendar: z.string().optional(),
  climate: z.string().optional(),
  solarPower: z.string().optional(),
  media: z.string().optional(),
  people: z.array(z.string()).default([]),
  locks: z.array(z.string()).default([]),
  lights: z.array(z.string()).default([]),
});
export type Context = z.infer<typeof Context>;

export const Layout = z.object({
  faces: z.array(Face).min(1),
  context: Context,
  // Times are shown on a 24-hour clock everywhere.
  clock24: z.boolean().default(false),
  // Where Hearth's own weather is for, when the home has no weather source of its own.
  weather: z.object({ name: z.string(), latitude: z.number(), longitude: z.number(), unit: z.enum(["F", "C"]).default("F") }).optional(),
  standby: z.object({
    active: z.string(),
    idleSeconds: z.number().int().min(0), // 0 = never start on its own
    // Standby's own color; when absent it follows the home face.
    tint: z.string().optional(),
    // Facts the standby faces should leave out: weather, next, inside, doors, playing, solar.
    hide: z.array(z.string()).default([]),
    // Which collection of paintings the Art face shows.
    art: z.string().default("vangogh"),
    // Playlists of paintings chosen by hand. The Art face shows one as "playlist:<id>".
    // Each work is kept whole, so a playlist outlives changes to the museums' collections.
    playlists: z
      .array(
        z.object({
          id: z.string(),
          name: z.string(),
          // Whether other profiles see it too. `owner` is set by the server on a playlist that
          // belongs to someone else; such a playlist can be shown but not changed.
          shared: z.boolean().default(false),
          owner: z.string().optional(),
          works: z.array(z.object({ title: z.string(), artist: z.string(), date: z.string(), image: z.string(), link: z.string(), ratio: z.number().optional() })),
        }),
      )
      .default([]),
    // Each face's own choices, by face id. Anything a face leaves unset follows the settings above.
    faces: z
      .record(
        z.string(),
        z.object({
          tint: z.string().optional(),
          font: z.string().optional(),
          hide: z.array(z.string()).optional(),
          art: z.string().optional(),
          // What sits in each of the face's widget slots, in reading order.
          slots: z.array(z.string()).optional(),
          // The face's own choices (a frame, a mat, a layout), by choice id.
          options: z.record(z.string(), z.string()).optional(),
        }),
      )
      .default({}),
  }),
});
export type Layout = z.infer<typeof Layout>;

export function entityIds(layout: Layout): string[] {
  const ids = new Set<string>();
  for (const face of layout.faces)
    for (const w of face.widgets) {
      if (w.entity) ids.add(w.entity);
      for (const id of w.entities ?? []) ids.add(id);
    }
  const c = layout.context;
  for (const id of [c.weather, c.sun, c.calendar, c.climate, c.solarPower, c.media]) if (id) ids.add(id);
  for (const id of [...c.people, ...c.locks, ...c.lights]) ids.add(id);
  return [...ids];
}

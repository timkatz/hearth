// The handful of facts standby faces show beside the clock, read from the home's state.
import type { FaceContext } from "./types";
import { conditionText, degrees, nextEventText, num } from "../lib/format";
import { board } from "../lib/board.svelte";
import { home } from "../lib/home.svelte";

export function summary(context: FaceContext) {
  const weather = home.get(context.weather);
  const climate = home.live(context.climate);
  const media = home.get(context.media);
  const solar = home.live(context.solarPower);
  const unlocked = context.locks.filter((id) => home.get(id)?.state === "unlocked").length;
  const reachableLocks = context.locks.filter((id) => home.live(id)).length;
  const solarValue = num(solar?.state);
  const facts = {
    temperature: weather ? degrees(weather.attributes.temperature) : undefined,
    condition: conditionText(weather),
    next: nextEventText(home.get(context.calendar)),
    inside: climate ? degrees(climate.attributes.current_temperature) : undefined,
    doors: reachableLocks ? (unlocked ? `${unlocked} unlocked` : "All locked") : undefined,
    doorsOpen: unlocked > 0,
    playing: media?.state === "playing" && typeof media.attributes.media_title === "string" ? media.attributes.media_title : undefined,
    solar: solarValue === undefined ? undefined : `${Math.round(solarValue * 10) / 10} ${solar?.attributes.unit_of_measurement ?? ""}`.trim(),
    solarValue,
  };
  // Anything left off this face (or, failing a choice for it, off all faces) comes back empty.
  const hidden = new Set(context.hide ?? board.layout?.standby.hide ?? []);
  if (hidden.has("weather")) facts.temperature = undefined;
  if (hidden.has("next")) facts.next = undefined;
  if (hidden.has("inside")) facts.inside = undefined;
  if (hidden.has("doors")) facts.doors = undefined;
  if (hidden.has("playing")) facts.playing = undefined;
  if (hidden.has("solar")) facts.solar = undefined;
  return facts;
}

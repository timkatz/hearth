// The standby face catalogue. A new face is one component file plus one line here.
import type { Component } from "svelte";
import type { StandbyProps } from "../types";
import Art from "./Art.svelte";
import Aurora from "./Aurora.svelte";
import Blush from "./Blush.svelte";
import Calendar from "./Calendar.svelte";
import Day from "./Day.svelte";
import Digital from "./Digital.svelte";
import Duo from "./Duo.svelte";
import Flip from "./Flip.svelte";
import Float from "./Float.svelte";
import Glance from "./Glance.svelte";
import Landscape from "./Landscape.svelte";
import Neon from "./Neon.svelte";
import Night from "./Night.svelte";
import Numerals from "./Numerals.svelte";
import Rings from "./Rings.svelte";
import Solar from "./Solar.svelte";
import Stacked from "./Stacked.svelte";
import Tall from "./Tall.svelte";
import Weather from "./Weather.svelte";
import Widgets from "./Widgets.svelte";
import Words from "./Words.svelte";
import World from "./World.svelte";

export interface StandbyFace {
  id: string;
  name: string;
  component: Component<StandbyProps>;
  /** Follows the standby color. */
  color?: boolean;
  /** Set in type, so its typeface can be changed (faces with drawn numerals cannot). */
  font?: boolean;
  /** The facts it can show, each of which can be switched off: weather, next, inside, doors, playing, solar. */
  facts?: string[];
  /** Its widget slots, by position name, each of which can hold any small widget. */
  slots?: { names: string[]; defaults: string[] };
  /** Hangs paintings, from a collection that can be chosen. */
  art?: boolean;
}

export const standbyFaces: StandbyFace[] = [
  { id: "numerals", name: "Numerals", component: Numerals, font: true },
  { id: "blush", name: "Blush", component: Blush, font: true },
  {
    id: "widgets",
    name: "Widgets",
    component: Widgets,
    color: true,
    font: true,
    slots: { names: ["Top left", "Top right", "Bottom left", "Bottom right"], defaults: ["date", "analog", "music", "weather"] },
  },
  { id: "tall", name: "Tall", component: Tall, color: true },
  { id: "art", name: "Art", component: Art, font: true, art: true },
  { id: "landscape", name: "Landscape", component: Landscape, font: true },
  { id: "duo", name: "Duo", component: Duo, color: true },
  { id: "neon", name: "Neon", component: Neon, color: true },
  { id: "weather", name: "Weather", component: Weather, font: true, facts: ["weather", "inside"] },
  { id: "calendar", name: "Calendar", component: Calendar, font: true, facts: ["next"] },
  { id: "day", name: "Day", component: Day, font: true },
  { id: "digital", name: "Digital", component: Digital, color: true, font: true, facts: ["weather", "next", "inside", "doors", "playing", "solar"] },
  { id: "stacked", name: "Stacked", component: Stacked, color: true, font: true },
  { id: "flip", name: "Flip", component: Flip, font: true },
  { id: "words", name: "Words", component: Words, color: true, font: true },
  { id: "rings", name: "Rings", component: Rings, font: true },
  { id: "world", name: "World", component: World, color: true, font: true },
  { id: "glance", name: "Glance", component: Glance, color: true, font: true, facts: ["weather", "next", "inside", "doors", "solar"] },
  { id: "solar", name: "Solar", component: Solar, font: true },
  { id: "aurora", name: "Aurora", component: Aurora },
  { id: "float", name: "Float", component: Float, color: true, font: true },
  { id: "night", name: "Night", component: Night },
];

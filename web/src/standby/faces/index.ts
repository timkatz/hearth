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
}

export const standbyFaces: StandbyFace[] = [
  { id: "numerals", name: "Numerals", component: Numerals },
  { id: "blush", name: "Blush", component: Blush },
  { id: "widgets", name: "Widgets", component: Widgets },
  { id: "tall", name: "Tall", component: Tall },
  { id: "art", name: "Art", component: Art },
  { id: "landscape", name: "Landscape", component: Landscape },
  { id: "duo", name: "Duo", component: Duo },
  { id: "neon", name: "Neon", component: Neon },
  { id: "weather", name: "Weather", component: Weather },
  { id: "calendar", name: "Calendar", component: Calendar },
  { id: "day", name: "Day", component: Day },
  { id: "digital", name: "Digital", component: Digital },
  { id: "stacked", name: "Stacked", component: Stacked },
  { id: "flip", name: "Flip", component: Flip },
  { id: "words", name: "Words", component: Words },
  { id: "rings", name: "Rings", component: Rings },
  { id: "world", name: "World", component: World },
  { id: "glance", name: "Glance", component: Glance },
  { id: "solar", name: "Solar", component: Solar },
  { id: "aurora", name: "Aurora", component: Aurora },
  { id: "float", name: "Float", component: Float },
  { id: "night", name: "Night", component: Night },
];

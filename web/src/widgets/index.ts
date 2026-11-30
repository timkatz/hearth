// Widget type -> the component that draws it. A new widget is one file plus one line here.
import type { Component } from "svelte";
import type { Widget } from "../../../shared/layout";
import AssistTile from "./AssistTile.svelte";
import CalendarTile from "./CalendarTile.svelte";
import CameraTile from "./CameraTile.svelte";
import ClimateTile from "./ClimateTile.svelte";
import ClockTile from "./ClockTile.svelte";
import EnergyTile from "./EnergyTile.svelte";
import FanTile from "./FanTile.svelte";
import LightTile from "./LightTile.svelte";
import ListTile from "./ListTile.svelte";
import MediaTile from "./MediaTile.svelte";
import RemoteTile from "./RemoteTile.svelte";
import SceneTile from "./SceneTile.svelte";
import ScenesTile from "./ScenesTile.svelte";
import SecureTile from "./SecureTile.svelte";
import VacuumTile from "./VacuumTile.svelte";
import WeatherTile from "./WeatherTile.svelte";

export const widgets: Record<Widget["type"], Component<{ widget: Widget }>> = {
  clock: ClockTile,
  light: LightTile,
  lock: SecureTile,
  cover: SecureTile,
  climate: ClimateTile,
  fan: FanTile,
  vacuum: VacuumTile,
  energy: EnergyTile,
  scene: SceneTile,
  scenes: ScenesTile,
  media: MediaTile,
  camera: CameraTile,
  calendar: CalendarTile,
  list: ListTile,
  assist: AssistTile,
  weather: WeatherTile,
  remote: RemoteTile,
};

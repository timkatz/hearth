<script lang="ts">
  // Where today's energy came from and went: solar, grid, battery and the home, joined by
  // the routes energy actually took. A dot travels each route that carried any.
  import type { EnergyDay } from "../../../shared/protocol";

  let { day }: { day: EnergyDay } = $props();
  const kwh = (n: number) => (n >= 100 ? Math.round(n) : Math.round(n * 10) / 10);
  let hasBattery = $derived(day.batteryIn > 0 || day.batteryOut > 0);

  // Each route between two nodes, and whether it was used today.
  let routes = $derived([
    { id: "solar-home", d: "M163 71C168 104 192 119 216 122", color: "#ffb340", on: day.solar > 0 },
    { id: "solar-grid", d: "M137 71C132 104 108 119 84 122", color: "#b98cff", on: day.gridOut > 0 },
    { id: "grid-home", d: "M85 128H215", color: "#64a8ff", on: day.gridIn > 0 },
    { id: "solar-battery", d: "M150 74V176", color: "#ff7eb6", on: day.batteryIn > 0 },
    { id: "battery-home", d: "M163 179C168 152 192 137 216 134", color: "#5fd6c0", on: day.batteryOut > 0 },
  ]);
</script>

<svg viewBox="0 0 300 250" role="img" aria-label="Energy today: solar {kwh(day.solar)} kilowatt hours, home used {kwh(day.home)}">
  {#each routes as route (route.id)}
    {#if route.on && (hasBattery || !route.id.includes("battery"))}
      <path id="energy-{route.id}" d={route.d} fill="none" stroke={route.color} stroke-width="1.8" stroke-linecap="round" />
      <circle r="3.4" fill={route.color}>
        <animateMotion dur="3.2s" repeatCount="indefinite"><mpath href="#energy-{route.id}" /></animateMotion>
      </circle>
    {/if}
  {/each}

  <g text-anchor="middle" fill="#fff" font-weight="700">
    <circle cx="150" cy="44" r="30" fill="rgba(255,179,64,0.16)" stroke="#ffb340" stroke-width="2.2" />
    <text x="150" y="42" font-size="15">{kwh(day.solar)}</text>
    <text x="150" y="56" font-size="9" font-weight="600" opacity="0.8">kWh</text>
    <text x="150" y="9" font-size="10.5" font-weight="600">Solar</text>

    <circle cx="55" cy="128" r="30" fill="rgba(100,168,255,0.16)" stroke="#64a8ff" stroke-width="2.2" />
    <text x="55" y="124" font-size="11">↓ {kwh(day.gridIn)}</text>
    <text x="55" y="138" font-size="11" fill="#d7c2ff">↑ {kwh(day.gridOut)}</text>
    <text x="55" y="172" font-size="10.5" font-weight="600">Grid</text>

    <circle cx="245" cy="128" r="30" fill="rgba(255,255,255,0.16)" stroke="#fff" stroke-width="2.2" />
    <text x="245" y="126" font-size="15">{kwh(day.home)}</text>
    <text x="245" y="140" font-size="9" font-weight="600" opacity="0.8">kWh</text>
    <text x="245" y="172" font-size="10.5" font-weight="600">Home</text>

    {#if hasBattery}
      <circle cx="150" cy="206" r="30" fill="rgba(95,214,192,0.16)" stroke="#5fd6c0" stroke-width="2.2" />
      <text x="150" y="202" font-size="11" fill="#ffc2dc">↓ {kwh(day.batteryIn)}</text>
      <text x="150" y="216" font-size="11">↑ {kwh(day.batteryOut)}</text>
      <text x="150" y="248" font-size="10.5" font-weight="600">Battery</text>
    {/if}
  </g>
</svg>

<style>
  svg {
    width: 100%;
    height: 100%;
  }
</style>

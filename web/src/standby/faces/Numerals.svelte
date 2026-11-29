<script lang="ts">
  // A dial that is mostly numerals: four huge figures and two thick hands on one flat color.
  import type { StandbyProps } from "../types";

  let { now }: StandbyProps = $props();
  let minutes = $derived(now.getMinutes() + now.getSeconds() / 60);
  let hours = $derived((now.getHours() % 12) + minutes / 60);
  let day = $derived(now.toLocaleDateString(undefined, { weekday: "short" }).toUpperCase() + " " + now.getDate());
</script>

<div class="sb">
  <svg viewBox="-100 -100 200 200" role="img" aria-label="Analog clock">
    <g style="font-family: var(--font-rounded)" font-size="64" font-weight="700" fill="#0f2a1c" text-anchor="middle" dominant-baseline="central">
      <text y="-62" letter-spacing="-3">12</text>
      <text x="68">3</text>
      <text y="64">6</text>
      <text x="-68">9</text>
    </g>
    <text x="-56" y="84" font-size="9" font-weight="700" fill="#fff" text-anchor="middle">{day}</text>
    <line y1="0" y2="-52" stroke="#fff" stroke-width="7" stroke-linecap="round" transform="rotate({hours * 30})" />
    <line y1="0" y2="-88" stroke="#fff" stroke-width="7" stroke-linecap="round" transform="rotate({minutes * 6})" />
    <line y1="18" y2="-96" stroke="#fff" stroke-width="1" transform="rotate({now.getSeconds() * 6})" />
    <circle r="3" fill="#fff" />
    <circle r="1.2" fill="#3f9d63" />
  </svg>
</div>

<style>
  .sb {
    width: 100%;
    height: 100%;
    display: flex;
    align-items: center;
    justify-content: center;
    background: radial-gradient(circle at 50% 42%, #4fb173, #2f8a54);
  }
  svg {
    height: 100%;
    max-width: 100%;
    aspect-ratio: 1;
  }
</style>

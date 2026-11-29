<script lang="ts">
  // A quiet dial in one soft color: pale numerals pressed into the face, darker hands.
  import type { StandbyProps } from "../types";

  let { now }: StandbyProps = $props();
  let minutes = $derived(now.getMinutes() + now.getSeconds() / 60);
  let hours = $derived((now.getHours() % 12) + minutes / 60);
  const marks = Array.from({ length: 12 }, (_, i) => i + 1);
</script>

<div class="sb">
  <svg viewBox="-100 -100 200 200" role="img" aria-label="Analog clock">
    {#each marks as n (n)}
      {@const a = (n * Math.PI) / 6}
      <text
        x={Math.sin(a) * 78}
        y={-Math.cos(a) * 78}
        font-size="15"
        font-weight="500"
        fill="rgba(255,255,255,0.55)"
        text-anchor="middle"
        dominant-baseline="central"
        transform="rotate({n * 30} {Math.sin(a) * 78} {-Math.cos(a) * 78})">{n}</text
      >
    {/each}
    <line y1="8" y2="-48" stroke="#8c4257" stroke-width="5" stroke-linecap="round" transform="rotate({hours * 30})" />
    <line y1="8" y2="-74" stroke="#8c4257" stroke-width="5" stroke-linecap="round" transform="rotate({minutes * 6})" />
    <line y1="16" y2="-82" stroke="#f2a7c0" stroke-width="1.4" stroke-linecap="round" transform="rotate({now.getSeconds() * 6})" />
    <circle r="3.2" fill="#f2a7c0" />
  </svg>
</div>

<style>
  .sb {
    width: 100%;
    height: 100%;
    display: flex;
    align-items: center;
    justify-content: center;
    background: radial-gradient(circle at 50% 40%, #dcc0c2, #c9a4a8);
  }
  svg {
    height: 100%;
    max-width: 100%;
    aspect-ratio: 1;
  }
</style>

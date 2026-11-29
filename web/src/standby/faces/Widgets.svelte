<script lang="ts">
  // Four small widgets on a calm color. Which widget sits in each corner is chosen per face.
  import SlotCell from "../SlotCell.svelte";
  import type { StandbyProps } from "../types";

  let { now, context }: StandbyProps = $props();
  const DEFAULTS = ["date", "analog", "music", "weather"];
  let slots = $derived(DEFAULTS.map((fallback, i) => context.slots?.[i] ?? fallback));
  let layout = $derived(context.options?.layout ?? "four");
  let shown = $derived(slots.slice(0, layout === "two" ? 2 : layout === "three" ? 3 : 4));
</script>

<div class="sb" class:tinted={context.tinted} class:black={context.options?.ground === "black"} data-part="Layout">
  <div class="grid layout-{layout}">
    {#each shown as slot, i (i)}
      <div class="place"><SlotCell index={i} kind={slot} {now} {context} /></div>
    {/each}
  </div>
</div>

<style>
  .sb {
    --ink: #1d2a26;
    --soft: #4c625b;
    width: 100%;
    height: 100%;
    display: flex;
    align-items: center;
    justify-content: center;
    background: #a7bcb4;
    color: var(--ink);
  }
  /* A chosen color replaces the sage, with light text to suit any of them. */
  .sb.tinted {
    --ink: #fff;
    --soft: rgba(255, 255, 255, 0.72);
    background: linear-gradient(160deg, var(--tint-light), var(--tint-deep));
  }
  .sb.black {
    --ink: #fff;
    --soft: rgba(255, 255, 255, 0.66);
    background: #000;
  }
  /* On black, a chosen color goes into the type instead of the background. */
  .sb.black.tinted {
    --ink: color-mix(in srgb, var(--tint-light) 78%, #fff);
    --soft: color-mix(in srgb, var(--tint-light) 62%, #888);
    background: #000;
  }
  .grid {
    height: 88%;
    aspect-ratio: 1;
    max-width: 92%;
    display: grid;
    grid-template-columns: 1fr 1fr;
    grid-template-rows: 1fr 1fr;
    gap: 4cqh;
  }
  .place {
    min-width: 0;
    min-height: 0;
  }
  /* Three: one tall slot on the left, two stacked on the right. */
  .layout-three .place:first-child {
    grid-row: span 2;
  }
  /* Two: side by side, each as large as it can be. */
  .grid.layout-two {
    grid-template-rows: 1fr;
    height: 62%;
    aspect-ratio: 2;
  }
</style>

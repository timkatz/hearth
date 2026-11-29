<script lang="ts">
  // Four small widgets on a calm color. Which widget sits in each corner is chosen per face.
  import { timeText } from "../../lib/format";
  import { timeInWords } from "../../lib/words";
  import { summary } from "../summary";
  import type { StandbyProps } from "../types";

  let { now, context }: StandbyProps = $props();
  const DEFAULTS = ["date", "analog", "music", "weather"];
  // Slots choose what is shown here, so nothing is hidden on top of that.
  let s = $derived(summary({ ...context, hide: [] }));
  let slots = $derived(DEFAULTS.map((fallback, i) => context.slots?.[i] ?? fallback));
  let minutes = $derived(now.getMinutes() + now.getSeconds() / 60);
  let hours = $derived((now.getHours() % 12) + minutes / 60);
  const ticks = Array.from({ length: 60 }, (_, i) => i);
  let layout = $derived(context.options?.layout ?? "four");
  let shown = $derived(slots.slice(0, layout === "two" ? 2 : layout === "three" ? 3 : 4));
  let edit = $derived(context.editing);

  // While arranging: tap a slot to choose what goes in it, or drag it onto another to swap them.
  let dragging = $state<number | null>(null);
  let over = $state<number | null>(null);
  function slotAt(event: PointerEvent): number | null {
    const cell = document.elementFromPoint(event.clientX, event.clientY)?.closest<HTMLElement>("[data-slot]");
    return cell ? Number(cell.dataset.slot) : null;
  }
  function down(event: PointerEvent, i: number) {
    if (!edit) return;
    dragging = i;
    over = i;
    (event.currentTarget as HTMLElement).setPointerCapture(event.pointerId);
  }
  function move(event: PointerEvent) {
    if (dragging !== null) over = slotAt(event);
  }
  function up(event: PointerEvent) {
    if (!edit || dragging === null) return;
    const target = slotAt(event);
    if (target !== null && target !== dragging) edit.swap(dragging, target);
    else edit.select(dragging);
    dragging = null;
    over = null;
  }
</script>

<div class="sb" class:tinted={context.tinted} class:black={context.options?.ground === "black"} class:editing={!!edit} data-part="Layout">
  <div class="grid layout-{layout}">
    {#each shown as slot, i (i)}
      <!-- svelte-ignore a11y_no_static_element_interactions -->
      <div
        class="cell"
        class:selected={edit?.selected === i}
        class:target={dragging !== null && over === i && dragging !== i}
        class:lifted={dragging === i}
        data-slot={i}
        onpointerdown={(event) => down(event, i)}
        onpointermove={move}
        onpointerup={up}
      >
        {#if edit && slot === "none"}<span class="label">Empty</span>{/if}
        {#if slot === "date"}
          <span class="label"><b>{now.toLocaleDateString(undefined, { weekday: "short" })}</b> {now.toLocaleDateString(undefined, { month: "short" })}</span>
          <span class="day">{now.getDate()}</span>
        {:else if slot.startsWith("analog")}
          {@const dark = slot === "analog-dark"}
          {@const bare = slot === "analog-minimal"}
          {@const hand = dark || bare ? "var(--ink)" : "#1d2a26"}
          <svg viewBox="-100 -100 200 200" aria-hidden="true">
            {#if !bare}<circle r="96" fill={dark ? "#15171c" : "#f4f6f5"} />{/if}
            {#if slot === "analog-numerals"}
              <g style="font-family: var(--font-rounded)" font-size="30" font-weight="700" fill="#1d2a26" text-anchor="middle" dominant-baseline="central">
                <text y="-68">12</text><text x="70">3</text><text y="70">6</text><text x="-70">9</text>
              </g>
            {:else if bare}
              {#each [0, 3, 6, 9] as q (q)}<line y1="-92" y2="-78" stroke="var(--ink)" stroke-width="5" stroke-linecap="round" transform="rotate({q * 30})" />{/each}
            {:else}
              {#each ticks as t (t)}
                <line y1="-90" y2={t % 5 === 0 ? -76 : -84} stroke={dark ? "#fff" : "#1d2a26"} stroke-opacity={dark && t % 5 ? 0.45 : 1} stroke-width={t % 5 === 0 ? 2.6 : 1} transform="rotate({t * 6})" />
              {/each}
            {/if}
            <line y1="10" y2="-48" stroke={dark ? "#fff" : hand} stroke-width="6" stroke-linecap="round" transform="rotate({hours * 30})" />
            <line y1="10" y2="-78" stroke={dark ? "#fff" : hand} stroke-width="4" stroke-linecap="round" transform="rotate({minutes * 6})" />
            <line y1="18" y2="-84" stroke="#ff9f0a" stroke-width="1.6" transform="rotate({now.getSeconds() * 6})" />
            <circle r="4" fill="#ff9f0a" />
          </svg>
        {:else if slot === "time"}
          <span class="big">{timeText(now)}</span>
          <span class="label">{now.toLocaleDateString(undefined, { weekday: "long" })}</span>
        {:else if slot === "time-seconds"}
          <span class="big tight">{timeText(now)}<small>{String(now.getSeconds()).padStart(2, "0")}</small></span>
          <span class="label">{now.toLocaleDateString(undefined, { weekday: "long" })}</span>
        {:else if slot === "words"}
          <span class="words">{timeInWords(now.getHours(), now.getMinutes())}</span>
        {:else if slot === "weather"}
          {#if s.temperature}
            <span class="big">{s.temperature}</span>
            <span class="label">{s.condition}</span>
          {:else}
            <span class="label">Weather</span>
            <span class="value">Not set up</span>
          {/if}
        {:else if slot === "inside"}
          <span class="big">{s.inside ?? "–"}</span>
          <span class="label">Inside</span>
        {:else if slot === "music"}
          <span class="label">{s.playing ? "Playing" : "Music"}</span>
          <span class="value">{s.playing ?? "Not playing"}</span>
        {:else if slot === "next"}
          <span class="label">Next</span>
          <span class="value">{s.next ?? "Nothing coming up"}</span>
        {:else if slot === "solar"}
          <span class="big small">{s.solar ?? "–"}</span>
          <span class="label">Solar now</span>
        {:else if slot === "doors"}
          <span class="label">Doors</span>
          <span class="value">{s.doors ?? "No locks"}</span>
        {/if}
      </div>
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
  /* Three: one tall slot on the left, two stacked on the right. */
  .layout-three .cell:first-child {
    grid-row: span 2;
  }
  /* Two: side by side, each as large as it can be. */
  .grid.layout-two {
    grid-template-rows: 1fr;
    height: 62%;
    aspect-ratio: 2;
  }
  /* Arranging: every slot shows its outline; the chosen one and a drop target stand out. */
  .editing .cell {
    outline: 0.35cqh dashed color-mix(in srgb, var(--ink) 28%, transparent);
    outline-offset: 1.4cqh;
    border-radius: 2.4cqh;
    cursor: grab;
    touch-action: none;
    transition: transform 160ms ease, opacity 160ms ease;
  }
  .editing .cell.selected {
    outline: 0.6cqh solid var(--blue);
  }
  .editing .cell.target {
    outline: 0.6cqh solid var(--green);
    transform: scale(1.04);
  }
  .editing .cell.lifted {
    opacity: 0.55;
    transform: scale(0.94);
  }
  .editing .cell > :global(*) {
    pointer-events: none;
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
  .cell {
    container-type: size;
    min-width: 0;
    min-height: 0;
    display: flex;
    flex-direction: column;
    justify-content: center;
  }
  .label {
    font-size: 10cqmin;
    font-weight: 600;
    color: var(--soft);
  }
  .label b {
    color: var(--ink);
    font-weight: 700;
  }
  .day {
    font-family: var(--font-rounded);
    font-size: 62cqmin;
    line-height: 0.95;
    font-weight: 500;
  }
  svg {
    height: 100%;
    width: 100%;
  }
  .value {
    font-size: 15cqmin;
    font-weight: 700;
    line-height: 1.1;
  }
  .big {
    font-family: var(--font-rounded);
    font-size: min(40cqmin, 36cqw);
    line-height: 1;
    font-weight: 500;
    white-space: nowrap;
  }
  .big.tight {
    font-size: min(30cqmin, 26cqw);
  }
  .big small {
    margin-left: 0.15em;
    font-size: 0.45em;
    color: var(--soft);
  }
  .words {
    font-family: var(--font-rounded);
    font-size: 15cqmin;
    hyphens: none;
    overflow-wrap: normal;
    line-height: 1.08;
    font-weight: 700;
    text-wrap: balance;
  }
  .big.small {
    font-size: min(26cqmin, 22cqw);
  }
</style>

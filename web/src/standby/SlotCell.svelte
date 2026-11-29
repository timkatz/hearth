<script lang="ts">
  // One widget slot on a standby face: draws the small widget chosen for it, sized to its own
  // box, and while the face is being arranged can be tapped to choose it or dragged to swap.
  import { timeText } from "../lib/format";
  import { timeInWords } from "../lib/words";
  import { slotDrag } from "./slots.svelte";
  import { summary } from "./summary";
  import type { FaceContext } from "./types";

  let { index, kind, now, context }: { index: number; kind: string; now: Date; context: FaceContext } = $props();
  // Slots choose what is shown here, so nothing is hidden on top of that.
  let s = $derived(summary({ ...context, hide: [] }));
  let edit = $derived(context.editing);
  let minutes = $derived(now.getMinutes() + now.getSeconds() / 60);
  let hours = $derived((now.getHours() % 12) + minutes / 60);
  const ticks = Array.from({ length: 60 }, (_, i) => i);

  function slotAt(event: PointerEvent): number | null {
    const cell = document.elementFromPoint(event.clientX, event.clientY)?.closest<HTMLElement>("[data-slot]");
    return cell ? Number(cell.dataset.slot) : null;
  }
  function down(event: PointerEvent) {
    if (!edit) return;
    slotDrag.from = index;
    slotDrag.over = index;
    (event.currentTarget as HTMLElement).setPointerCapture(event.pointerId);
  }
  function move(event: PointerEvent) {
    if (edit && slotDrag.from !== null) slotDrag.over = slotAt(event);
  }
  function up(event: PointerEvent) {
    if (!edit || slotDrag.from === null) return;
    const target = slotAt(event);
    if (target !== null && target !== slotDrag.from) edit.swap(slotDrag.from, target);
    else edit.select(slotDrag.from);
    slotDrag.from = null;
    slotDrag.over = null;
  }
</script>

<!-- svelte-ignore a11y_no_static_element_interactions -->
<div
  class="cell"
  class:editing={!!edit}
  class:selected={edit?.selected === index}
  class:target={!!edit && slotDrag.from !== null && slotDrag.over === index && slotDrag.from !== index}
  class:lifted={!!edit && slotDrag.from === index}
  data-slot={index}
  onpointerdown={down}
  onpointermove={move}
  onpointerup={up}
>
  {#if edit && kind === "none"}<span class="label">Empty</span>{/if}
  {#if kind === "date"}
    <span class="label"><b>{now.toLocaleDateString(undefined, { weekday: "short" })}</b> {now.toLocaleDateString(undefined, { month: "short" })}</span>
    <span class="day">{now.getDate()}</span>
  {:else if kind.startsWith("analog")}
    {@const dark = kind === "analog-dark"}
    {@const bare = kind === "analog-minimal"}
    {@const hand = dark || bare ? "var(--ink)" : "#1d2a26"}
    <svg viewBox="-100 -100 200 200" aria-hidden="true">
      {#if !bare}<circle r="96" fill={dark ? "#15171c" : "#f4f6f5"} />{/if}
      {#if kind === "analog-numerals"}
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
  {:else if kind === "time"}
    <span class="big">{timeText(now)}</span>
    <span class="label">{now.toLocaleDateString(undefined, { weekday: "long" })}</span>
  {:else if kind === "time-seconds"}
    <span class="big tight">{timeText(now)}<small>{String(now.getSeconds()).padStart(2, "0")}</small></span>
    <span class="label">{now.toLocaleDateString(undefined, { weekday: "long" })}</span>
  {:else if kind === "words"}
    <span class="words">{timeInWords(now.getHours(), now.getMinutes())}</span>
  {:else if kind === "weather"}
    {#if s.temperature}
      <span class="big">{s.temperature}</span>
      <span class="label">{s.condition}</span>
    {:else}
      <span class="label">Weather</span>
      <span class="value">Not set up</span>
    {/if}
  {:else if kind === "inside"}
    <span class="big">{s.inside ?? "–"}</span>
    <span class="label">Inside</span>
  {:else if kind === "music"}
    <span class="label">{s.playing ? "Playing" : "Music"}</span>
    <span class="value">{s.playing ?? "Not playing"}</span>
  {:else if kind === "next"}
    <span class="label">{s.next ? `Next · ${s.next.time}` : "Next"}</span>
    <span class="value">{s.next?.title ?? "Nothing coming up"}</span>
  {:else if kind === "solar"}
    <span class="big small">{s.solar ?? "–"}</span>
    <span class="label">Solar now</span>
  {:else if kind === "solar-ring" || kind === "day-ring"}
    <!-- a ring that fills: solar against a 6 kW roof, or the day from midnight to midnight -->
    {@const part = kind === "solar-ring" ? Math.max(0, Math.min(1, (s.solarValue ?? 0) / 6)) : (now.getHours() * 60 + now.getMinutes()) / 1440}
    <div class="ring">
      <svg viewBox="-50 -50 100 100" aria-hidden="true">
        <circle r="42" class="track" />
        <circle r="42" class="fill" class:sun={kind === "solar-ring"} stroke-dasharray="{Math.max(0.01, part) * 263.9} 263.9" transform="rotate(-90)" />
      </svg>
      <span class="ring-text">
        <b>{kind === "solar-ring" ? (s.solarValue === undefined ? "–" : Math.round(s.solarValue * 10) / 10) : `${Math.round(part * 100)}%`}</b>
        <small>{kind === "solar-ring" ? "kW" : "of day"}</small>
      </span>
    </div>
  {:else if kind === "doors"}
    <span class="label">Doors</span>
    <span class="value">{s.doors ?? "No locks"}</span>
  {/if}
</div>

<style>
  .cell {
    container-type: size;
    width: 100%;
    height: 100%;
    min-width: 0;
    min-height: 0;
    display: flex;
    flex-direction: column;
    justify-content: center;
    color: var(--ink, currentColor);
  }
  /* Arranging: every slot shows its outline; the chosen one and a drop target stand out. */
  .cell.editing {
    outline: 0.35cqh dashed color-mix(in srgb, var(--ink, #fff) 28%, transparent);
    outline-offset: 1.4cqh;
    border-radius: 2.4cqh;
    cursor: grab;
    touch-action: none;
    transition: transform 160ms ease, opacity 160ms ease;
  }
  .cell.editing.selected {
    outline: 0.6cqh solid var(--blue);
  }
  .cell.editing.target {
    outline: 0.6cqh solid var(--green);
    transform: scale(1.04);
  }
  .cell.editing.lifted {
    opacity: 0.55;
    transform: scale(0.94);
  }
  .cell.editing > :global(*) {
    pointer-events: none;
  }
  .label {
    font-size: 10cqmin;
    font-weight: 600;
    color: var(--soft, currentColor);
  }
  .label b {
    color: var(--ink, currentColor);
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
  .ring {
    position: relative;
    width: 100%;
    height: 100%;
  }
  .ring svg {
    position: absolute;
    inset: 0;
  }
  .track,
  .fill {
    fill: none;
    stroke-width: 9;
  }
  .track {
    stroke: color-mix(in srgb, var(--ink, #fff) 16%, transparent);
  }
  .fill {
    stroke: var(--accent, var(--ink, #fff));
    stroke-linecap: round;
  }
  .fill.sun {
    stroke: #ffd60a;
  }
  .ring-text {
    position: absolute;
    inset: 0;
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    line-height: 1;
  }
  .ring-text b {
    font-family: var(--font-rounded);
    font-size: 26cqmin;
    font-weight: 700;
  }
  .ring-text small {
    font-size: 11cqmin;
    font-weight: 600;
    color: var(--soft, currentColor);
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
    color: var(--soft, currentColor);
  }
  .big.small {
    font-size: min(26cqmin, 22cqw);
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
</style>

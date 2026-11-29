<script lang="ts">
  // The clock on a face. Tap it for the standby clock; its styles are chosen in its detail card.
  import type { Widget } from "../../../shared/layout";
  import { clock } from "../lib/clock.svelte";
  import { timeParts } from "../lib/format";
  import { ui } from "../lib/ui.svelte";
  import { timeInWords } from "../lib/words";

  let { widget }: { widget: Widget } = $props();

  const STYLES = ["analog", "numerals", "digital", "date", "words"] as const;
  type Style = (typeof STYLES)[number];
  const NAMES: Record<Style, string> = { analog: "Analog", numerals: "Numerals", digital: "Digital", date: "Date", words: "Words" };

  // ?clock=digital shows a style for this visit without saving it.
  const asked = new URLSearchParams(location.search).get("clock");
  let chosen = $derived(asked ?? widget.style);
  let style = $derived<Style>(STYLES.includes(chosen as Style) ? (chosen as Style) : "analog");
  let now = $derived(clock.now);
  let t = $derived(timeParts(now));
  let seconds = $derived(now.getSeconds());
  let minutes = $derived(now.getMinutes() + seconds / 60);
  let hours = $derived((now.getHours() % 12) + minutes / 60);
  const ticks = Array.from({ length: 12 }, (_, i) => i);
  const numerals = [12, 3, 6, 9];
</script>

<div class="slot">
<button
  class="clock glass-edge {style}"
  class:round={style === "analog" || style === "numerals"}
  aria-label="Clock, {NAMES[style]} style. Tap for the standby clock."
  onclick={() => (ui.standby = true)}
>
  {#if style === "analog" || style === "numerals"}
    <svg viewBox="-100 -100 200 200" aria-hidden="true">
      {#if style === "analog"}
        {#each ticks as i (i)}
          <line y1="-86" y2="-70" stroke="#fff" stroke-width="5" stroke-linecap="round" transform="rotate({i * 30})" />
        {/each}
      {:else}
        {#each numerals as n, i (n)}
          <text
            x={[0, 68, 0, -68][i]}
            y={[-68, 0, 68, 0][i]}
            text-anchor="middle"
            dominant-baseline="central"
            font-size="34"
            font-weight="700"
            fill="#fff">{n}</text
          >
        {/each}
      {/if}
      <line y1="6" y2="-46" stroke="#fff" stroke-width="7" stroke-linecap="round" transform="rotate({hours * 30})" />
      <line y1="6" y2="-78" stroke="#fff" stroke-width="5" stroke-linecap="round" transform="rotate({minutes * 6})" />
      <line y1="12" y2="-84" stroke="#fff" stroke-width="1.6" stroke-linecap="round" transform="rotate({seconds * 6})" />
      <circle r="4.5" fill="#fff" />
    </svg>
  {:else if style === "digital"}
    <span class="big">{t.hour}:{t.minute}</span>
    <span class="small">{t.ampm}</span>
  {:else if style === "date"}
    <span class="small">{now.toLocaleDateString(undefined, { weekday: "long" })}</span>
    <span class="big">{now.getDate()}</span>
    <span class="small">{t.hour}:{t.minute} {t.ampm}</span>
  {:else}
    <span class="words">{timeInWords(now.getHours(), now.getMinutes())}</span>
  {/if}
</button>
</div>

<style>
  .slot {
    container-type: size;
    width: 100%;
    height: 100%;
    display: flex;
    align-items: center;
    justify-content: center;
  }
  .clock {
    container-type: size;
    box-sizing: border-box;
    position: relative;
    width: 100%;
    height: 100%;
    padding: 0.75rem;
    border-radius: var(--radius-tile);
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    gap: 0.1rem;
    background: var(--glass);
    backdrop-filter: var(--blur);
    -webkit-backdrop-filter: var(--blur);
    box-shadow: var(--glass-rim), var(--glass-shadow);
  }
  /* The dial styles sit in a circle of glass instead of a tile. */
  .clock.round {
    width: min(100cqw, 100cqh);
    height: min(100cqw, 100cqh);
    padding: 0;
    border-radius: 50%;
  }
  svg {
    width: 100%;
    height: 100%;
  }
  .big {
    font-family: var(--font-rounded);
    font-size: min(34cqw, 46cqh);
    line-height: 1;
    font-weight: 700;
    letter-spacing: -0.03em;
    font-variant-numeric: tabular-nums;
  }
  .small {
    font-size: 1rem;
    font-weight: 600;
    color: var(--ink-2);
  }
  .words {
    font-size: min(13cqw, 17cqh);
    line-height: 1.1;
    font-weight: 700;
    letter-spacing: -0.02em;
    text-align: center;
  }
</style>

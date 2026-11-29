<script lang="ts">
  // Numerals drawn as single tall strokes. Hours and minutes are two pairs, side by side on a
  // wide screen and stacked on a tall one, with a line beneath for the date or something else.
  import { STROKES } from "../../lib/Strokes.svelte";
  import { summary } from "../summary";
  import type { StandbyProps } from "../types";

  let { now, context }: StandbyProps = $props();
  let o = $derived(context.options ?? {});
  let s = $derived(summary({ ...context, hide: [] }));
  const two = (n: number) => String(n).padStart(2, "0");
  let hour = $derived(o.hours === "24-hour" ? now.getHours() : now.getHours() % 12 || 12);
  let pairs = $derived([two(hour), two(now.getMinutes())]);
  const WEIGHT: Record<string, number> = { light: 6, regular: 11, bold: 17 };
  let weight = $derived(WEIGHT[o.weight ?? "regular"] ?? 11);
  let under = $derived(
    o.under === "weather" ? (s.temperature ? `${s.temperature} ${s.condition ?? ""}` : "Weather not set up")
    : o.under === "next-event" ? (s.next ? `${s.next.title} · ${s.next.time}` : "Nothing coming up")
    : o.under === "nothing" ? ""
    : now.toLocaleDateString(undefined, { weekday: "long", month: "long", day: "numeric" }),
  );
</script>

<div class="sb wp-plain" data-part="Clock">
  <div class="digits" role="img" aria-label="{pairs[0]}:{pairs[1]}">
    {#each pairs as pair, i (i)}
      <svg viewBox="-10 -8 156 216" preserveAspectRatio="xMidYMid meet" aria-hidden="true">
        <path d={STROKES[pair[0]!]} style:stroke-width={weight} />
        <path d={STROKES[pair[1]!]} transform="translate(74 0)" style:stroke-width={weight} />
      </svg>
    {/each}
  </div>
  {#if under}<span class="under" data-part="Extras">{under}</span>{/if}
</div>

<style>
  .sb {
    box-sizing: border-box;
    width: 100%;
    height: 100%;
    padding: 5cqh 4cqw;
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    gap: 3cqh;
  }
  .digits {
    flex: 1;
    min-height: 0;
    width: 100%;
    display: flex;
    align-items: stretch;
    justify-content: center;
    gap: 5cqw;
  }
  svg {
    flex: 1;
    min-width: 0;
    min-height: 0;
    max-width: 44cqw;
  }
  path {
    fill: none;
    stroke: rgba(255, 255, 255, 0.72);
    stroke-linecap: round;
    stroke-linejoin: round;
  }
  .under {
    font-size: max(4cqh, 1rem);
    font-weight: 700;
    text-align: center;
  }
  /* A tall screen: hours above minutes, each pair as wide as the screen allows. */
  @container (orientation: portrait) {
    .digits {
      flex-direction: column;
      align-items: center;
      gap: 2cqh;
    }
    svg {
      max-width: 78cqw;
      width: 100%;
    }
  }
</style>

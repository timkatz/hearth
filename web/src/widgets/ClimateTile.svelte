<script lang="ts">
  import type { Widget } from "../../../shared/layout";
  import { num } from "../lib/format";
  import { home } from "../lib/home.svelte";
  import Icon from "../lib/Icon.svelte";

  let { widget }: { widget: Widget } = $props();
  let climate = $derived(home.live(widget.entity));
  let target = $derived(num(climate?.attributes.temperature));
  let inside = $derived(num(climate?.attributes.current_temperature));
  // The big number is what you set; when the system is off, it is what the room reads.
  let shown = $derived(target ?? inside);
  let detail = $derived.by(() => {
    if (!climate) return "Unavailable";
    const doing = String(climate.attributes.hvac_action ?? climate.state).replace(/_/g, " ");
    const label = doing.replace(/^./, (c) => c.toUpperCase());
    return target !== undefined && inside !== undefined ? `${label} · ${Math.round(inside)}° inside` : label;
  });

  function nudge(by: number) {
    if (climate && target !== undefined) home.call(climate.id, "set_temperature", { temperature: target + by });
  }

  // Styles: "reading" is the number alone; "dial" draws where it sits in the thermostat's
  // range; "both" shows what is set beside what the room reads.
  let style = $derived(widget.style ?? "reading");
  let doing = $derived(String(climate?.attributes.hvac_action ?? ""));
  let share = $derived.by(() => {
    const low = num(climate?.attributes.min_temp) ?? 50;
    const high = num(climate?.attributes.max_temp) ?? 90;
    return shown === undefined || high <= low ? 0 : Math.min(1, Math.max(0, (shown - low) / (high - low)));
  });
  // The dial is three quarters of a circle, open at the bottom.
  const SWEEP = 0.75 * 2 * Math.PI * 44;
</script>

<section class="tile climate style-{style}" class:heating={doing === "heating"} class:cooling={doing === "cooling"} class:failed={climate && home.failed[climate.id]} aria-label="Thermostat">
  <div class="read">
    {#if style === "dial"}
      <svg viewBox="0 0 100 100" aria-hidden="true">
        <circle class="track" cx="50" cy="50" r="44" stroke-dasharray="{SWEEP} 999" />
        <circle class="fill" cx="50" cy="50" r="44" stroke-dasharray="{SWEEP * share} 999" />
      </svg>
    {/if}
    <span class="target">{shown === undefined ? "--" : Math.round(shown)}</span>
    {#if style === "both" && target !== undefined && inside !== undefined}
      <span class="inside"><b>{Math.round(inside)}°</b> inside</span>
    {/if}
  </div>
  <span class="tile-label">
    <span class="tile-name">{(widget.name || home.name(widget.entity))}</span>
    <span class="tile-state">{style === "both" && target !== undefined ? detail.split(" · ")[0] : detail}</span>
  </span>
  <button class="step down" aria-label="Lower temperature" disabled={target === undefined} onclick={() => nudge(-1)}>
    <Icon name="down" size="2rem" />
  </button>
  <button class="step up" aria-label="Raise temperature" disabled={target === undefined} onclick={() => nudge(1)}>
    <Icon name="up" size="2rem" />
  </button>
</section>

<style>
  /* Large: the reading above; below it the arrows either side of the name. Each smaller
     shape further down rearranges the same four pieces for the cell it has. */
  .tile {
    display: grid;
    grid-template: "read read read" minmax(0, 1fr) "down label up" auto / auto minmax(0, 1fr) auto;
    align-items: center;
    justify-items: center;
    padding: 1rem;
    gap: 0.25rem 0.5rem;
  }
  .read {
    grid-area: read;
    position: relative;
    align-self: stretch;
    justify-self: stretch;
    min-height: 0;
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 0.15em 1.25rem;
  }
  .target {
    font-family: var(--font-rounded);
    font-size: min(11rem, 46cqh, 40cqw);
    line-height: 0.95;
    font-weight: 600;
    letter-spacing: -0.03em;
    font-variant-numeric: tabular-nums;
  }
  .inside {
    font-size: 1.05rem;
    color: var(--ink-2);
    text-align: left;
    line-height: 1.15;
  }
  .inside b {
    display: block;
    font-family: var(--font-rounded);
    font-size: 2.1em;
    font-weight: 600;
    color: var(--ink, inherit);
  }
  .tile-label {
    grid-area: label;
  }
  .tile-name {
    display: -webkit-box;
    -webkit-line-clamp: 2;
    line-clamp: 2;
    -webkit-box-orient: vertical;
    overflow: hidden;
  }
  .tile-state {
    white-space: nowrap;
    overflow: hidden;
    text-overflow: ellipsis;
  }
  .down { grid-area: down; }
  .up { grid-area: up; }
  .step {
    width: 3.25rem;
    height: 3.25rem;
    border-radius: 50%;
    background: none;
    display: flex;
    align-items: center;
    justify-content: center;
    transition: transform 160ms cubic-bezier(0.3, 1.4, 0.5, 1);
  }
  .step:active {
    transform: scale(0.85);
    background: var(--glass-raised);
  }
  .step:disabled {
    opacity: 0.35;
  }

  /* The dial: an arc behind a smaller reading, warm while heating and cool while cooling. */
  .read svg {
    position: absolute;
    inset: 0;
    width: 100%;
    height: 100%;
    transform: rotate(135deg);
  }
  .read circle {
    fill: none;
    stroke-width: 7;
    stroke-linecap: round;
  }
  .track { stroke: color-mix(in srgb, currentColor 22%, transparent); }
  .fill { stroke: currentColor; transition: stroke-dasharray 400ms var(--ease-out, ease); }
  .heating .fill { stroke: #ff9f0a; }
  .cooling .fill { stroke: #64d2ff; }
  .style-dial .target {
    font-size: min(6.5rem, 30cqh, 26cqw);
  }

  /* Wide and short: the reading on the left, the name beside it, the arrows at the end. */
  @container (min-width: 15rem) and (max-height: 11rem) {
    .tile {
      grid-template: "read label down up" minmax(0, 1fr) / auto minmax(0, 1fr) auto auto;
      padding: 0.75rem 1rem 0.75rem 1.25rem;
      gap: 0.25rem 0.75rem;
    }
    .target { font-size: min(5.5rem, 62cqh); }
    .style-dial .target { font-size: min(3.25rem, 36cqh); }
    .style-dial .read { aspect-ratio: 1; height: 100%; }
    .inside { display: none; }
    .tile-label { justify-self: start; text-align: left; }
    .step { width: 2.75rem; height: 2.75rem; }
  }
  /* Narrow and tall: the reading, the name, then the arrows side by side. */
  @container (max-width: 15rem) and (min-height: 11rem) {
    .tile {
      grid-template: "read read" minmax(0, 1fr) "label label" auto "down up" auto / 1fr 1fr;
      padding: 0.9rem 0.6rem 0.6rem;
    }
    .read { flex-direction: column; }
    .target { font-size: min(7rem, 58cqw, 34cqh); }
    .style-dial .target { font-size: min(4.25rem, 34cqw); }
    .inside { text-align: center; font-size: 0.95rem; }
    .inside b { display: inline; font-size: 1.2em; }
  }
  /* Small: the reading and its name. The arrows are on its card. */
  @container (max-width: 15rem) and (max-height: 11rem) {
    .tile {
      grid-template: "read" minmax(0, 1fr) "label" auto / minmax(0, 1fr);
      padding: 0.7rem 0.5rem;
      gap: 0.1rem;
    }
    .target { font-size: min(5.5rem, 46cqh, 48cqw); }
    .style-dial .target { font-size: min(3rem, 26cqh, 28cqw); }
    .inside, .step { display: none; }
    .tile-name { -webkit-line-clamp: 1; line-clamp: 1; }
  }
</style>

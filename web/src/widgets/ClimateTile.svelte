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
</script>

<section class="tile" class:failed={climate && home.failed[climate.id]} aria-label="Thermostat">
  <div class="target">{shown === undefined ? "--" : Math.round(shown)}</div>
  <div class="row">
    <button class="step" aria-label="Lower temperature" disabled={target === undefined} onclick={() => nudge(-1)}>
      <Icon name="down" size="2rem" />
    </button>
    <span class="tile-label">
      <span class="tile-name">{(widget.name || home.name(widget.entity))}</span>
      <span class="tile-state">{detail}</span>
    </span>
    <button class="step" aria-label="Raise temperature" disabled={target === undefined} onclick={() => nudge(1)}>
      <Icon name="up" size="2rem" />
    </button>
  </div>
</section>

<style>
  .tile {
    justify-content: space-between;
    padding: 1.25rem 1rem 1rem;
    gap: 0;
  }
  .target {
    flex: 1;
    display: flex;
    align-items: center;
    font-family: var(--font-rounded);
    font-size: min(11rem, 44cqh);
    line-height: 1;
    font-weight: 600;
    letter-spacing: -0.03em;
    font-variant-numeric: tabular-nums;
  }
  .row {
    width: 100%;
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 0.5rem;
  }
  .step {
    width: 3.5rem;
    height: 3.5rem;
    flex-shrink: 0;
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
</style>

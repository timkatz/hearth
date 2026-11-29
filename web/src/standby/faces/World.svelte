<script lang="ts">
  // Four places at once, each on its own pane of glass. Home is the lit one.
  import type { StandbyProps } from "../types";

  let { now }: StandbyProps = $props();
  // Fixed for now; these become per-face settings when standby faces are customizable.
  const zones: { label: string; zone?: string }[] = [
    { label: "Home" },
    { label: "New York", zone: "America/New_York" },
    { label: "London", zone: "Europe/London" },
    { label: "Tokyo", zone: "Asia/Tokyo" },
  ];
  const time = (zone?: string) => now.toLocaleTimeString("en-US", { hour: "numeric", minute: "2-digit", timeZone: zone });
  const day = (zone?: string) => now.toLocaleDateString("en-US", { weekday: "long", timeZone: zone });
</script>

<div class="sb wp-waves">
  {#each zones as z (z.label)}
    {@const [clock, ampm] = time(z.zone).split(" ")}
    <div class="pane glass-edge" class:home={!z.zone}>
      <span class="place">{z.label}</span>
      <span class="time">{clock}<small>{ampm}</small></span>
      <span class="day">{day(z.zone)}</span>
    </div>
  {/each}
</div>

<style>
  .sb {
    box-sizing: border-box;
    width: 100%;
    height: 100%;
    padding: 4cqh 3cqw;
    display: grid;
    grid-template-columns: 1fr 1fr;
    grid-template-rows: 1fr 1fr;
    gap: 3cqh 2cqw;
  }
  .pane {
    position: relative;
    min-width: 0;
    min-height: 0;
    border-radius: 5cqh;
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    gap: 0.5cqh;
    background: var(--glass);
    box-shadow: var(--glass-rim), var(--glass-shadow);
  }
  .pane.home::before {
    display: none;
  }
  .pane.home {
    background: var(--tile-on);
    color: var(--tint-ink);
    box-shadow: 0 0.7rem 1.8rem rgba(0, 0, 30, 0.2);
  }
  .place {
    font-size: max(4.4cqh, 1rem);
    font-weight: 700;
  }
  .time {
    font-family: var(--font-rounded);
    font-size: min(19cqh, 13cqw);
    line-height: 1;
    font-weight: 600;
    letter-spacing: -0.03em;
    font-variant-numeric: tabular-nums;
  }
  small {
    margin-left: 0.6cqw;
    font-size: 0.26em;
    font-weight: 700;
    letter-spacing: 0;
  }
  .day {
    font-size: max(3.6cqh, 0.9rem);
    font-weight: 600;
    opacity: 0.75;
  }
  @container (orientation: portrait) {
    .sb {
      grid-template-columns: 1fr;
      grid-template-rows: repeat(4, 1fr);
    }
    .time {
      font-size: min(11cqh, 22cqw);
    }
  }
</style>

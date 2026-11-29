<script lang="ts">
  // Hour over minute, as large as the screen allows, in the face's color.
  import { timeParts } from "../../lib/format";
  import type { StandbyProps } from "../types";

  let { now }: StandbyProps = $props();
  let t = $derived(timeParts(now));
</script>

<div class="sb wp-glow">
  <div class="digits">
    <span>{t.hour.padStart(2, "0")}</span>
    <span class="minute">{t.minute}</span>
  </div>
  <div class="date">{now.toLocaleDateString(undefined, { weekday: "long", month: "long", day: "numeric" })}</div>
</div>

<style>
  .sb {
    width: 100%;
    height: 100%;
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    gap: 2.5cqh;
  }
  .digits {
    display: flex;
    flex-direction: column;
    align-items: center;
    font-family: var(--font-rounded);
    font-size: min(43cqh, 44cqw);
    line-height: 0.84;
    font-weight: 800;
    letter-spacing: -0.04em;
    font-variant-numeric: tabular-nums;
  }
  .minute {
    color: color-mix(in srgb, var(--tint-light) 45%, white);
  }
  .date {
    font-size: max(4cqh, 1rem);
    font-weight: 600;
  }
</style>

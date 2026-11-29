<script lang="ts">
  import { dateText, timeParts } from "../../lib/format";
  import type { StandbyProps } from "../types";

  let { now }: StandbyProps = $props();
  let t = $derived(timeParts(now));
</script>

<div class="sb">
  <div class="row">
    <div class="card">{t.hour}<i></i></div>
    <div class="card">{t.minute}<i></i></div>
  </div>
  <div class="foot">{t.ampm ? `${t.ampm} · ` : ""}{dateText(now)}</div>
</div>

<style>
  .sb {
    width: 100%;
    height: 100%;
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    gap: 5cqh;
    background: #0a0a0c;
  }
  .row {
    display: flex;
    gap: 3cqw;
  }
  .card {
    position: relative;
    width: 34cqw;
    height: 56cqh;
    border-radius: 4cqh;
    background: linear-gradient(#1d1e24 0 50%, #15161b 50% 100%);
    display: flex;
    align-items: center;
    justify-content: center;
    font-size: 44cqh;
    font-weight: 700;
    letter-spacing: -0.04em;
    font-variant-numeric: tabular-nums;
    box-shadow: 0 2cqh 6cqh rgba(0, 0, 0, 0.6);
  }
  /* the hinge line across the middle of each card */
  .card i {
    position: absolute;
    left: 0;
    right: 0;
    top: 50%;
    height: 0.5cqh;
    margin-top: -0.25cqh;
    background: #0a0a0c;
  }
  .foot {
    font-size: max(4cqh, 1rem);
    font-weight: 600;
    color: var(--ink-2);
    letter-spacing: 0.04em;
  }
  @container (orientation: portrait) {
    .card {
      width: 44cqw;
      height: 30cqh;
      font-size: 30cqw;
    }
  }
</style>

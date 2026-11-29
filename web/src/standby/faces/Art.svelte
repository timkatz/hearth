<script lang="ts">
  // A painting on the wall: one work at a time from the chosen collection, changing every
  // few minutes, with its title and painter. Works come from The Met's public-domain collection.
  import { board } from "../../lib/board.svelte";
  import { timeText } from "../../lib/format";
  import { remote } from "../../lib/remote.svelte";
  import type { StandbyProps } from "../types";

  interface Artwork {
    title: string;
    artist: string;
    date: string;
    image: string;
  }

  let { now, context }: StandbyProps = $props();
  const CHANGE_EVERY_MS = 3 * 60_000;
  // ?art=renaissance shows another collection for this visit without saving it.
  const asked = new URLSearchParams(location.search).get("art");
  let collection = $derived(asked ?? context.art ?? board.layout?.standby.art ?? "vangogh");
  const works = remote<Artwork[]>(() => `/api/art?collection=${encodeURIComponent(collection)}`, () => collection, 6 * 3600_000);
  let list = $derived(Array.isArray(works.data) ? works.data : []);
  let work = $derived(list.length ? list[Math.floor(now.getTime() / CHANGE_EVERY_MS) % list.length] : undefined);
</script>

<div class="sb">
  {#if work}
    <!-- The same picture, blurred, fills the wall behind it so no screen shape leaves black bars. -->
    <img class="wall" src={work.image} alt="" />
    <img class="work" src={work.image} alt="{work.title} by {work.artist}" />
    <div class="caption">
      <b>{work.title}</b>
      <span>{work.artist}{work.date ? `, ${work.date}` : ""}</span>
    </div>
  {:else}
    <div class="empty">{works.failed ? "The art collection can't be reached right now." : "Hanging the first painting…"}</div>
  {/if}
  <div class="time">{timeText(now)}</div>
</div>

<style>
  .sb {
    position: relative;
    width: 100%;
    height: 100%;
    overflow: hidden;
    background: #14110f;
  }
  .wall {
    position: absolute;
    inset: -8%;
    width: 116%;
    height: 116%;
    object-fit: cover;
    filter: blur(6cqh) brightness(0.42) saturate(1.1);
  }
  .work {
    position: absolute;
    inset: 5cqh 5cqw 15cqh;
    width: calc(100% - 10cqw);
    height: calc(100% - 20cqh);
    object-fit: contain;
    filter: drop-shadow(0 2cqh 4cqh rgba(0, 0, 0, 0.55));
  }
  .caption {
    position: absolute;
    left: 5cqw;
    right: 22cqw;
    bottom: 4cqh;
    display: flex;
    flex-direction: column;
    text-shadow: 0 0.2cqh 1.2cqh rgba(0, 0, 0, 0.6);
  }
  .caption b {
    font-size: max(3.8cqh, 1rem);
    font-weight: 700;
    white-space: nowrap;
    overflow: hidden;
    text-overflow: ellipsis;
  }
  .caption span {
    font-size: max(3cqh, 0.9rem);
    font-weight: 500;
    opacity: 0.85;
    white-space: nowrap;
    overflow: hidden;
    text-overflow: ellipsis;
  }
  .time {
    position: absolute;
    right: 5cqw;
    bottom: 4cqh;
    font-family: var(--font-rounded);
    font-size: max(7cqh, 1.4rem);
    line-height: 1;
    font-weight: 700;
    text-shadow: 0 0.2cqh 1.2cqh rgba(0, 0, 0, 0.6);
  }
  .empty {
    position: absolute;
    inset: 0;
    display: flex;
    align-items: center;
    justify-content: center;
    font-size: max(4cqh, 1rem);
    font-weight: 600;
    opacity: 0.8;
  }
</style>

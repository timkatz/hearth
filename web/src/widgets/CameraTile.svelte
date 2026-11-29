<script lang="ts">
  // A camera: a fresh picture every few seconds on the tile. Tap it for the large live view.
  import type { Widget } from "../../../shared/layout";
  import { clock } from "../lib/clock.svelte";
  import { home } from "../lib/home.svelte";
  import { ui } from "../lib/ui.svelte";

  let { widget }: { widget: Widget } = $props();
  const REFRESH_SECONDS = 5;
  let camera = $derived(home.live(widget.entity));
  // A new address every few seconds makes the browser fetch a new picture.
  let tick = $derived(Math.floor(clock.now.getTime() / (REFRESH_SECONDS * 1000)));
  let failed = $state(false);
  let src = $derived(widget.entity ? `/api/camera?entity=${encodeURIComponent(widget.entity)}&t=${tick}` : "");
</script>

<button class="tile" aria-label="{widget.name || home.name(widget.entity)} camera: open the live view" onclick={() => (ui.detail = widget.id)}>
  {#if camera && !failed}
    <img {src} alt="{widget.name || home.name(widget.entity)} camera" onerror={() => (failed = true)} />
  {/if}
  <span class="name">{widget.name || home.name(widget.entity)}</span>
  {#if !camera || failed}<span class="tile-state">{camera ? "No picture right now" : "Unavailable"}</span>{/if}
</button>

<style>
  .tile {
    padding: 0;
    background: #0d0f14;
    backdrop-filter: none;
    -webkit-backdrop-filter: none;
  }
  img {
    position: absolute;
    inset: 0;
    width: 100%;
    height: 100%;
    object-fit: cover;
  }
  .name {
    position: absolute;
    left: 0.9rem;
    bottom: 0.75rem;
    padding: 0.25rem 0.7rem;
    border-radius: 0.8rem;
    background: rgba(0, 0, 0, 0.5);
    font-size: 0.9375rem;
    font-weight: 600;
  }
</style>

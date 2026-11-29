<script lang="ts">
  import type { Widget } from "../../../shared/layout";
  import { home } from "../lib/home.svelte";
  import Icon from "../lib/Icon.svelte";

  let { widget }: { widget: Widget } = $props();
  let player = $derived(home.live(widget.entity));
  let playing = $derived(player?.state === "playing");
  let title = $derived(
    typeof player?.attributes.media_title === "string" ? player.attributes.media_title : player ? "Not playing" : "Unavailable",
  );
  const send = (service: string) => player && home.call(player.id, service);
</script>

<section class="tile" class:failed={player && home.failed[player.id]} aria-label="Now playing">
  <span class="tile-label">
    <span class="tile-name">{title}</span>
    <span class="tile-state">{(widget.name || home.name(widget.entity))}</span>
  </span>
  <div class="transport">
    <button aria-label="Previous track" disabled={!player} onclick={() => send("media_previous_track")}>
      <Icon name="previous" size="1.9rem" />
    </button>
    <button aria-label={playing ? "Pause" : "Play"} disabled={!player} onclick={() => send("media_play_pause")}>
      <Icon name={playing ? "pause" : "play"} size="2.6rem" />
    </button>
    <button aria-label="Next track" disabled={!player} onclick={() => send("media_next_track")}>
      <Icon name="next" size="1.9rem" />
    </button>
  </div>
</section>

<style>
  .tile {
    gap: 0.9rem;
  }
  .transport {
    display: flex;
    align-items: center;
    gap: 1.1rem;
  }
  button {
    width: 3.25rem;
    height: 3.25rem;
    border-radius: 50%;
    background: none;
    display: flex;
    align-items: center;
    justify-content: center;
    transition: transform 160ms cubic-bezier(0.3, 1.4, 0.5, 1);
  }
  button:active {
    transform: scale(0.85);
    background: var(--glass-raised);
  }
  button:disabled {
    opacity: 0.4;
  }
</style>

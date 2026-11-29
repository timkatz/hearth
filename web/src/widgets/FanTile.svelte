<script lang="ts">
  import type { Widget } from "../../../shared/layout";
  import { num } from "../lib/format";
  import { home } from "../lib/home.svelte";
  import Icon from "../lib/Icon.svelte";

  let { widget }: { widget: Widget } = $props();
  let fan = $derived(home.live(widget.entity));
  let on = $derived(fan?.state === "on");
  let detail = $derived.by(() => {
    if (!fan) return "Unavailable";
    if (!on) return "Off";
    const speed = num(fan.attributes.percentage);
    return speed === undefined ? "On" : `${Math.round(speed)}%`;
  });
</script>

<button
  class="tile"
  class:on
  class:failed={fan && home.failed[fan.id]}
  aria-pressed={on}
  disabled={!fan}
  onclick={() => fan && home.call(fan.id, "toggle")}
>
  <span class:spin={on}><Icon name="fan" /></span>
  <span class="tile-label">
    <span class="tile-name">{(widget.name || home.name(widget.entity))}</span>
    <span class="tile-state">{detail}</span>
  </span>
</button>

<style>
  span:first-child {
    display: flex;
  }
  .spin {
    animation: spin 2.4s linear infinite;
  }
  @keyframes spin {
    to {
      transform: rotate(360deg);
    }
  }
</style>

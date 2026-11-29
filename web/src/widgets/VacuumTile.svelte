<script lang="ts">
  // A robot vacuum: tap to start it, tap again while it cleans to send it home.
  import type { Widget } from "../../../shared/layout";
  import { num } from "../lib/format";
  import { home } from "../lib/home.svelte";
  import Icon from "../lib/Icon.svelte";

  let { widget }: { widget: Widget } = $props();
  let robot = $derived(home.live(widget.entity));
  let cleaning = $derived(robot?.state === "cleaning");
  let detail = $derived.by(() => {
    if (!robot) return "Unavailable";
    const state = robot.state.replace(/_/g, " ").replace(/^./, (c) => c.toUpperCase());
    const battery = num(robot.attributes.battery_level);
    return battery === undefined ? state : `${state} · ${Math.round(battery)}%`;
  });
</script>

<button
  class="tile"
  class:on={cleaning}
  class:failed={robot && home.failed[robot.id]}
  aria-pressed={cleaning}
  disabled={!robot}
  onclick={() => robot && home.call(robot.id, cleaning ? "return_to_base" : "start")}
>
  <Icon name="vacuum" />
  <span class="tile-label">
    <span class="tile-name">{(widget.name || home.name(widget.entity))}</span>
    <span class="tile-state">{detail}</span>
  </span>
</button>

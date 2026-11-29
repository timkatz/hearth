<script lang="ts">
  import type { Widget } from "../../../shared/layout";
  import { brightnessPercent } from "../lib/format";
  import { home } from "../lib/home.svelte";
  import Icon from "../lib/Icon.svelte";

  let { widget }: { widget: Widget } = $props();
  let light = $derived(home.live(widget.entity));
  let on = $derived(light?.state === "on");
  let detail = $derived.by(() => {
    if (!light) return "Unavailable";
    if (!on) return "Off";
    const percent = brightnessPercent(light);
    return percent === undefined ? "On" : `${percent}%`;
  });
</script>

<button
  class="tile"
  class:on
  class:failed={light && home.failed[light.id]}
  aria-pressed={on}
  disabled={!light}
  onclick={() => light && home.call(light.id, "toggle")}
>
  <Icon name="bulb" />
  <span class="tile-label">
    <span class="tile-name">{(widget.name || home.name(widget.entity))}</span>
    <span class="tile-state">{detail}</span>
  </span>
</button>

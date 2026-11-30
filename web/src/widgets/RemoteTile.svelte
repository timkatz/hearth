<script lang="ts">
  // A television's remote. The tile opens the remote itself: a touch pad and the buttons.
  import type { Widget } from "../../../shared/layout";
  import { home } from "../lib/home.svelte";
  import Icon from "../lib/Icon.svelte";
  import { ui } from "../lib/ui.svelte";

  let { widget }: { widget: Widget } = $props();
  let tv = $derived(home.live(widget.entity));
  let on = $derived(tv?.state === "on");
</script>

<button class="tile" class:on class:failed={tv && home.failed[tv.id]} disabled={!tv} aria-label="{widget.name || home.name(widget.entity)}: open the remote" onclick={() => (ui.detail = widget.id)}>
  <Icon name="remote" />
  <span class="tile-label">
    <span class="tile-name">{widget.name || home.name(widget.entity)}</span>
    <span class="tile-state">{!tv ? "Unavailable" : on ? "Remote" : "Asleep"}</span>
  </span>
</button>

<script lang="ts">
  // Locks and garage doors. A tap secures one that is open; opening is done from its
  // detail card, so a stray touch on the wall can't unlock the house.
  import type { Widget } from "../../../shared/layout";
  import { domainOf } from "../../../shared/protocol";
  import { home } from "../lib/home.svelte";
  import Icon from "../lib/Icon.svelte";
  import { ui } from "../lib/ui.svelte";

  let { widget }: { widget: Widget } = $props();
  let entity = $derived(home.live(widget.entity));
  let isLock = $derived(domainOf(widget.entity ?? "") === "lock");
  let secure = $derived(entity?.state === (isLock ? "locked" : "closed"));
  let stateText = $derived(entity ? entity.state.replace(/^./, (c) => c.toUpperCase()) : "Unavailable");

  function tap() {
    if (!entity) return;
    if (secure) ui.detail = widget.id;
    else home.call(entity.id, isLock ? "lock" : "close_cover");
  }
</script>


<button
  class="tile"
  class:on={entity && !secure}
  class:failed={entity && home.failed[entity.id]}
  disabled={!entity}
  onclick={tap}
>
  <Icon name={isLock ? (secure || !entity ? "lock" : "unlock") : "garage"} />
  <span class="tile-label">
    <span class="tile-name">{(widget.name || home.name(widget.entity))}</span>
    <span class="tile-state">{stateText}</span>
  </span>
</button>

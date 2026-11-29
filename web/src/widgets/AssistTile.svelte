<script lang="ts">
  // Voice is the next step of the proof of concept; this tile holds its place.
  import type { Widget } from "../../../shared/layout";
  import Icon from "../lib/Icon.svelte";

  let _props: { widget: Widget } = $props();
</script>

<button class="tile" disabled>
  <Icon name="mic" />
  <span class="tile-label">
    <span class="tile-name">Ask</span>
    <span class="tile-state">Coming next</span>
  </span>
</button>

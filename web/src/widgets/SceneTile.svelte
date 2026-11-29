<script lang="ts">
  import type { Widget } from "../../../shared/layout";
  import { home } from "../lib/home.svelte";
  import Icon, { type IconName } from "../lib/Icon.svelte";

  let { widget }: { widget: Widget } = $props();
  let scene = $derived(home.get(widget.entity));
  let ran = $state(false);

  // A scene has no icon of its own, so pick one from what it is called.
  let icon = $derived.by((): IconName => {
    const name = (scene?.name ?? "").toLowerCase();
    if (/night|sleep|bed|\boff\b/.test(name)) return "moon";
    if (/movie|film|tv|cinema/.test(name)) return "film";
    if (/away|leave|leaving|goodbye/.test(name)) return "leave";
    if (/morning|wake|day|\bon\b/.test(name)) return "sun";
    return "sparkle";
  });

  function run() {
    if (!scene) return;
    home.call(scene.id, "turn_on");
    ran = true;
    setTimeout(() => (ran = false), 900);
  }
</script>

<button class="tile" class:on={ran} class:failed={scene && home.failed[scene.id]} disabled={!scene} onclick={run}>
  <Icon name={icon} />
  <span class="tile-label">
    <span class="tile-name">{(widget.name || home.name(widget.entity))}</span>
    <span class="tile-state">Scene</span>
  </span>
</button>

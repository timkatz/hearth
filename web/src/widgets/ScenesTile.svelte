<script lang="ts">
  import type { Widget } from "../../../shared/layout";
  import { home } from "../lib/home.svelte";

  let { widget }: { widget: Widget } = $props();
  let scenes = $derived((widget.entities ?? []).map((id) => home.get(id)).filter((s) => !!s));
  let ran = $state<string | null>(null);

  function run(id: string) {
    home.call(id, "turn_on");
    ran = id;
    setTimeout(() => ran === id && (ran = null), 900);
  }
</script>

<section class="tile" aria-label="Scenes">
  {#each scenes as scene (scene.id)}
    <button class:ran={ran === scene.id} class:failed={home.failed[scene.id]} onclick={() => run(scene.id)}>
      {scene.name}
    </button>
  {/each}
</section>

<style>
  .tile {
    padding: 0.75rem;
    display: grid;
    grid-template-columns: repeat(2, minmax(0, 1fr));
    grid-auto-rows: 1fr;
    gap: 0.5rem;
  }
  button {
    border-radius: 1.1rem;
    padding: 0 0.5rem;
    background: var(--glass-raised);
    box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.22);
    font-size: 1rem;
    font-weight: 600;
    letter-spacing: -0.01em;
    transition:
      background 220ms ease,
      color 220ms ease,
      transform 160ms cubic-bezier(0.3, 1.4, 0.5, 1);
  }
  button:active {
    transform: scale(0.95);
  }
  button.ran {
    background: var(--tile-on);
    color: var(--ink-on);
  }
  button.failed {
    animation: shake 0.4s;
  }
</style>

<script lang="ts">
  // Choose a kind of widget to add. It lands at the end, then its settings open so you can pick what it shows.
  import { onMount } from "svelte";
  import { addWidget, board } from "../lib/board.svelte";
  import Icon from "../lib/Icon.svelte";
  import Sheet from "../lib/Sheet.svelte";
  import { ui } from "../lib/ui.svelte";
  import { KINDS, type WidgetKind } from "../widgets/catalog";

  let entities = $state<{ id: string }[]>([]);
  onMount(async () => {
    entities = await fetch("/api/entities").then((r) => r.json()).catch(() => []);
  });

  function add(kind: WidgetKind) {
    // Start with the first entity of the right kind that isn't already on the face.
    const used = new Set(board.layout?.faces[0]?.widgets.map((w) => w.entity));
    const candidates = kind.domain ? entities.filter((e) => e.id.startsWith(`${kind.domain}.`)) : [];
    const entity = (candidates.find((e) => !used.has(e.id)) ?? candidates[0])?.id;
    ui.sheet = { kind: "widget", id: addWidget(kind.type, kind.size, entity) };
  }
</script>

<Sheet title="Add a widget" onclose={() => (ui.sheet = null)}>
  <div class="kinds">
    {#each KINDS as kind (kind.type)}
      <button onclick={() => add(kind)}>
        <Icon name={kind.icon} size="1.9rem" />
        <span>{kind.name}</span>
      </button>
    {/each}
  </div>
</Sheet>

<style>
  .kinds {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(8.5rem, 1fr));
    gap: 0.75rem;
  }
  button {
    height: 6.5rem;
    padding: 0.5rem;
    border-radius: 1.3rem;
    background: rgba(255, 255, 255, 0.12);
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    gap: 0.5rem;
    font-size: 0.9375rem;
    font-weight: 600;
    line-height: 1.15;
  }
</style>

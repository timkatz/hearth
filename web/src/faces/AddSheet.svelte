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
  // Each kind's icon sits on its own color, the way settings icons do.
  const COLORS: Record<string, string> = {
    clock: "#ff9f0a", light: "#f5b800", climate: "#ff6b35", lock: "#30b455", cover: "#2fae96", fan: "#32a9c2",
    vacuum: "#5e5ce6", energy: "#f0a000", scene: "#bf5af2", media: "#ff375f", calendar: "#ff453a", list: "#0a84ff",
    camera: "#8e8e93", weather: "#2f9bd6",
  };
</script>

<Sheet title="Add a widget" onclose={() => (ui.sheet = null)}>
  <div class="kinds">
    {#each KINDS as kind (kind.type)}
      <button onclick={() => add(kind)}>
        <span class="chip" style:background={COLORS[kind.type] ?? "#636366"}><Icon name={kind.icon} size="1.35rem" /></span>
        <span>{kind.name}</span>
      </button>
    {/each}
  </div>
</Sheet>

<style>
  .kinds {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(9.5rem, 1fr));
    gap: 0.6rem;
  }
  button {
    height: 5.75rem;
    padding: 0.8rem 0.9rem;
    border-radius: 1.05rem;
    background: var(--fill);
    display: flex;
    flex-direction: column;
    align-items: flex-start;
    justify-content: space-between;
    text-align: left;
    font-size: 0.9375rem;
    font-weight: 600;
    line-height: 1.15;
    box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.06);
    transition: background 160ms ease, transform 160ms var(--ease-out);
  }
  button:active {
    transform: scale(0.97);
    background: var(--fill-hover);
  }
  .chip {
    width: 2.1rem;
    height: 2.1rem;
    border-radius: 0.6rem;
    display: flex;
    align-items: center;
    justify-content: center;
    color: #fff;
    box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.3), 0 1px 2px rgba(0, 0, 0, 0.25);
  }
</style>

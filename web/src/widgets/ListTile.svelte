<script lang="ts">
  // A shared list (groceries, family tasks). Tap an entry to tick it off.
  import type { Widget } from "../../../shared/layout";
  import type { ListItem } from "../../../shared/protocol";
  import { home } from "../lib/home.svelte";
  import Icon from "../lib/Icon.svelte";
  import { remote } from "../lib/remote.svelte";
  import { ui } from "../lib/ui.svelte";

  let { widget }: { widget: Widget } = $props();
  // The list entity's state is its count of open entries, so it changes whenever the list does.
  const list = remote<ListItem[]>(
    () => (widget.entity ? `/api/list?entity=${encodeURIComponent(widget.entity)}` : null),
    () => home.get(widget.entity)?.state,
    60_000,
  );
  let items = $derived(Array.isArray(list.data) ? list.data : []);
  let open = $derived(items.filter((item) => !item.done));
  let shown = $derived([...open, ...items.filter((item) => item.done)]);

  function toggle(item: ListItem) {
    if (!widget.entity) return;
    item.done = !item.done; // show it at once; the reload below confirms it
    void fetch("/api/list/toggle", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ entity: widget.entity, item: item.id, done: item.done }),
    }).finally(() => setTimeout(list.reload, 900));
  }
</script>

{#if home.needsIcloud(widget.entity)}
  <button class="tile signin" onclick={() => (ui.sheet = { kind: "settings" })}>
    <Icon name="list" size="2.4rem" />
    <span class="tile-label">
      <span class="tile-name">{widget.name || home.name(widget.entity)}</span>
      <span class="tile-state">Sign in to iCloud</span>
    </span>
  </button>
{:else}
<section class="tile" aria-label={(widget.name || home.name(widget.entity))}>
  <div class="head">
    <Icon name="list" size="1.6rem" />
    <span class="tile-label">
      <span class="tile-name">{(widget.name || home.name(widget.entity))}</span>
      <span class="tile-state">{list.failed ? "Unavailable" : open.length ? `${open.length} to get` : "All done"}</span>
    </span>
  </div>
  <ul>
    {#each shown as item (item.id)}
      <li>
        <button class:done={item.done} aria-pressed={item.done} onclick={() => toggle(item)}>
          <span class="check"></span>
          <span class="title">{item.title}</span>
        </button>
      </li>
    {/each}
  </ul>
</section>
{/if}

<style>
  .tile {
    container-type: size;
    align-items: stretch;
    justify-content: flex-start;
    padding: 1rem;
    gap: 0.6rem;
    text-align: left;
  }
  .head {
    display: flex;
    align-items: center;
    gap: 0.6rem;
  }
  ul {
    flex: 1;
    min-height: 0;
    margin: 0;
    padding: 0;
    list-style: none;
    overflow: hidden;
  }
  li button {
    width: 100%;
    min-height: 2.75rem;
    padding: 0;
    background: none;
    display: flex;
    align-items: center;
    gap: 0.6rem;
    text-align: left;
    font-size: 1.0625rem;
    font-weight: 600;
  }
  .check {
    width: 1.35rem;
    height: 1.35rem;
    flex-shrink: 0;
    border-radius: 50%;
    box-shadow: inset 0 0 0 2px rgba(255, 255, 255, 0.85);
  }
  .done .check {
    background: #fff;
    box-shadow: none;
  }
  .done .title {
    opacity: 0.55;
    text-decoration: line-through;
  }
  .title {
    white-space: nowrap;
    overflow: hidden;
    text-overflow: ellipsis;
  }
  /* One row high and wide: the name on the left, and the entries in columns beside it,
     two to a column, as many columns as fit. */
  @container (max-height: 12rem) {
    .tile {
      flex-direction: row;
      align-items: center;
      gap: 1.25rem;
    }
    .head {
      flex-shrink: 0;
      max-width: 40%;
    }
    ul {
      height: 100%;
      display: grid;
      grid-template-rows: repeat(2, minmax(0, 1fr));
      grid-auto-flow: column;
      grid-auto-columns: minmax(8rem, 1fr);
      column-gap: 1rem;
      align-items: center;
    }
    li button {
      min-height: 0;
    }
  }
  /* One small tile: only the name and how many are left. */
  @container (max-height: 12rem) and (max-width: 16rem) {
    ul {
      display: none;
    }
    .tile {
      justify-content: center;
    }
    .head {
      flex-direction: column;
      text-align: center;
      max-width: none;
    }
  }
  .tile.signin {
    align-items: center;
    justify-content: center;
    text-align: center;
    gap: 0.6rem;
  }
</style>

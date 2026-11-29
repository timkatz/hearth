<script lang="ts">
  // Change one widget: what it shows, its size, its style, where it sits, or remove it.
  import { onMount } from "svelte";
  import { board, moveWidget, removeWidget, updateWidget, widgetById } from "../lib/board.svelte";
  import Sheet from "../lib/Sheet.svelte";
  import { ui } from "../lib/ui.svelte";
  import { kindOf, SIZES, stylesOf } from "../widgets/catalog";

  let { id }: { id: string } = $props();
  let widget = $derived(widgetById(id));
  let kind = $derived(widget && kindOf(widget.type));
  let styles = $derived(widget ? stylesOf(widget.type) : []);
  let position = $derived(board.layout?.faces[0]?.widgets.findIndex((w) => w.id === id) ?? -1);
  let count = $derived(board.layout?.faces[0]?.widgets.length ?? 0);

  // Everything in the home of the kind this widget shows, to choose from.
  let choices = $state<{ id: string; name: string }[]>([]);
  onMount(async () => {
    const all: { id: string; name: string }[] = await fetch("/api/entities").then((r) => r.json()).catch(() => []);
    choices = all.sort((a, b) => a.name.localeCompare(b.name));
  });
  let matching = $derived(kind?.domain ? choices.filter((c) => c.id.startsWith(`${kind.domain}.`)) : []);

  function choose(entity: string) {
    const choice = choices.find((c) => c.id === entity);
    const fromIcloud = entity.includes(".icloud_");
    updateWidget(id, { entity, name: fromIcloud ? choice?.name.replace(" (iCloud)", "") : widget?.name });
  }

  function remove() {
    removeWidget(id);
    ui.sheet = null;
  }
</script>

<Sheet title={kind?.name ?? "Widget"} onclose={() => (ui.sheet = null)}>
  {#if widget}
    {#if kind?.domain}
      <label class="group">
        <span class="label">Shows</span>
        <select value={widget.entity} onchange={(event) => choose(event.currentTarget.value)}>
          {#if widget.entity && !matching.some((c) => c.id === widget.entity)}
            <option value={widget.entity}>{widget.entity}</option>
          {/if}
          {#each matching as choice (choice.id)}
            <option value={choice.id}>{choice.name}</option>
          {/each}
        </select>
      </label>
    {/if}

    {#if kind?.domain}
      <label class="group">
        <span class="label">Name</span>
        <input
          type="text"
          value={widget.name ?? ""}
          placeholder="Use the device's own name"
          onchange={(event) => updateWidget(id, { name: event.currentTarget.value.trim() || undefined })}
        />
      </label>
    {/if}

    {#if styles.length}
      <div class="group">
        <span class="label">Style</span>
        <div class="segments">
          {#each styles as style (style.id)}
            <button aria-pressed={(widget.style ?? styles[0]!.id) === style.id} onclick={() => updateWidget(id, { style: style.id })}>
              {style.name}
            </button>
          {/each}
        </div>
      </div>
    {/if}

    <div class="group">
      <span class="label">Size</span>
      <div class="segments">
        {#each SIZES as size (size.name)}
          <button aria-pressed={widget.w === size.w && widget.h === size.h} onclick={() => updateWidget(id, { w: size.w, h: size.h })}>
            {size.name}
          </button>
        {/each}
      </div>
    </div>

    <div class="group">
      <span class="label">Position</span>
      <div class="row">
        <button class="plain" disabled={position <= 0} onclick={() => moveWidget(id, -1)}>Move earlier</button>
        <button class="plain" disabled={position >= count - 1} onclick={() => moveWidget(id, 1)}>Move later</button>
      </div>
    </div>

    <button class="plain danger" onclick={remove}>Remove widget</button>
  {/if}
</Sheet>

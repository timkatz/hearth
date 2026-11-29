<script lang="ts">
  // One standby face drawn with its own color, typeface and choice of what to show.
  import type { Context } from "../../../shared/layout";
  import { faceLook } from "../lib/board.svelte";
  import { tintStyle } from "../lib/wallpapers";
  import type { StandbyFace } from "./faces";
  import { fontStyle } from "./fonts";
  import { summary } from "./summary";
  import type { SlotEditing } from "./types";

  let { face, now, context, editing }: { face: StandbyFace; now: Date; context: Context; editing?: SlotEditing } = $props();

  let look = $derived(faceLook(face.id));
  let Face = $derived(face.component);
  // The extra line some faces can carry along the bottom.
  let facts = $derived(summary({ ...context, hide: [] }));
  let also = $derived.by(() => {
    switch (look.options.also) {
      case "date":
        return now.toLocaleDateString(undefined, { weekday: "long", month: "long", day: "numeric" });
      case "weather":
        return facts.temperature ? `${facts.temperature} ${facts.condition ?? ""}` : "Weather not set up";
      case "next-event":
        return facts.next ? `${facts.next.title} · ${facts.next.time}` : "Nothing coming up";
      default:
        return "";
    }
  });
  let own = $derived({ ...context, hide: look.hide, art: look.art, slots: look.slots, tinted: look.tinted, options: look.options, editing });
</script>

<div class="face" style="{tintStyle(look.tint)};{face.font ? fontStyle(look.font) : ''}">
  <Face {now} context={own} />
  {#if also}<span class="also" data-part="Extras">{also}</span>{/if}
</div>

<style>
  .face {
    position: relative;
    width: 100%;
    height: 100%;
  }
  .also {
    position: absolute;
    left: 0;
    right: 0;
    bottom: 5cqh;
    text-align: center;
    font-size: max(3.6cqh, 0.95rem);
    font-weight: 600;
    color: rgba(255, 255, 255, 0.92);
    text-shadow: 0 0.2cqh 1.4cqh rgba(0, 0, 0, 0.55);
    pointer-events: none;
  }
</style>

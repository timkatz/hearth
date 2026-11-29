<script lang="ts">
  // One standby face drawn with its own color, typeface and choice of what to show.
  import type { Context } from "../../../shared/layout";
  import { faceLook } from "../lib/board.svelte";
  import { tintStyle } from "../lib/wallpapers";
  import type { StandbyFace } from "./faces";
  import { fontStyle } from "./fonts";
  import type { SlotEditing } from "./types";

  let { face, now, context, editing }: { face: StandbyFace; now: Date; context: Context; editing?: SlotEditing } = $props();

  let look = $derived(faceLook(face.id));
  let Face = $derived(face.component);
  let own = $derived({ ...context, hide: look.hide, art: look.art, slots: look.slots, tinted: look.tinted, options: look.options, editing });
</script>

<div class="face" style="{tintStyle(look.tint)};{face.font ? fontStyle(look.font) : ''}">
  <Face {now} context={own} />
</div>

<style>
  .face {
    width: 100%;
    height: 100%;
  }
</style>

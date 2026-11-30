<script lang="ts">
  // A painting on the wall: one work at a time from the chosen collection, changing every
  // few minutes, with its title and painter. Works come from The Met's public-domain collection.
  import { board } from "../../lib/board.svelte";
  import { timeText } from "../../lib/format";
  import { remote } from "../../lib/remote.svelte";
  import { artNav } from "../artNav.svelte";
  import { summary } from "../summary";
  import { rejected, trimmed } from "../trim";
  import type { StandbyProps } from "../types";

  interface Artwork {
    title: string;
    artist: string;
    date: string;
    image: string;
    ratio?: number;
  }

  let { now, context }: StandbyProps = $props();
  const EVERY_MS: Record<string, number> = { "1-min": 60_000, "3-min": 3 * 60_000, "10-min": 10 * 60_000, "1-hour": 3600_000 };
  let o = $derived(context.options ?? {});
  let changeEveryMs = $derived(EVERY_MS[o.every ?? ""] ?? 3 * 60_000);
  // "Screen edge": the screen's own bezel is the frame, and the mat runs out to it, as on a
  // picture-frame television. It needs a mat, so one is given if none was chosen.
  let bezel = $derived(o.size === "full-framed" || o.frame === "bezel");
  // There the chosen frame runs round the edge of the screen, not round the picture.
  let chosenFrame = $derived(o.frame === "bezel" ? "none" : (o.frame ?? "none"));
  let rim = $derived(bezel ? chosenFrame : "none");
  let frame = $derived(bezel ? "none" : chosenFrame);
  // Framed to the screen with neither frame nor mat chosen would be a bare picture: give it a mat.
  let mat = $derived(bezel && rim === "none" && (o.mat ?? "none") === "none" ? "medium" : (o.mat ?? "none"));
  const RIM: Record<string, string> = { none: "0cqh", black: "2.2cqh", white: "2.4cqh", oak: "3.2cqh", walnut: "3.2cqh", gold: "3.8cqh" };
  // "Mat" runs the mat's own color to the edges of the screen, the way a framed-art TV does:
  // the screen's bezel is the frame. It is styled as the light or the dark wall, by its color.
  const MAT_COLORS: Record<string, string> = { white: "#f8f7f3", cream: "#efe6d2", stone: "#b9b4aa", charcoal: "#3a3a3d", black: "#111113" };
  let matColor = $derived(o.matcolor ?? "white");
  let wallMat = $derived(bezel || (o.wall ?? "picture") === "mat");
  let wall = $derived(wallMat ? (["charcoal", "black"].includes(matColor) ? "dark" : "light") : (o.wall ?? "picture"));
  // The picture is hung as large as the wall allows, whatever size its file is. That needs
  // its proportions, which are known once it has loaded.
  let ratio = $state(1.3);
  function measure(event: Event) {
    const picture = event.currentTarget as HTMLImageElement;
    ratio = picture.naturalWidth / picture.naturalHeight || 1.3;
  }
  const SCALE: Record<string, number> = { large: 1, medium: 0.78, small: 0.56 };
  let scale = $derived(SCALE[o.size ?? "large"] ?? 1);
  // An earlier setting hid the clock; honor it.
  let corner = $derived(o.corner ?? (o.clock === "hidden" ? "nothing" : "clock"));
  let s = $derived(summary({ ...context, hide: [] }));
  // ?art=renaissance shows another collection for this visit without saving it.
  const asked = new URLSearchParams(location.search).get("art");
  let collection = $derived(asked ?? context.art ?? board.layout?.standby.art ?? "vangogh");
  const works = remote<Artwork[]>(() => `/api/art?collection=${encodeURIComponent(collection)}`, () => collection, 6 * 3600_000);
  // "Wide ones only" leaves out paintings much narrower than a screen, which a frame at
  // the screen's edge can only show with deep mats or a heavy crop. One whose size the
  // museum does not record is kept.
  const fitsShape = (w: Artwork) => o.shapes !== "wide" || w.ratio === undefined || w.ratio >= 1.3;
  // Shuffled: a fresh order each day, the same on every screen, so two screens side by side
  // still show the same painting. The order comes from mixing each address with the day.
  let day = $derived(Math.floor(now.getTime() / 86_400_000));
  const mixed = (text: string) => {
    let h = 2166136261;
    for (let i = 0; i < text.length; i++) h = Math.imul(h ^ text.charCodeAt(i), 16777619);
    return h >>> 0;
  };
  let list = $derived.by(() => {
    const shown = Array.isArray(works.data) ? works.data.filter((w) => !rejected.has(w.image) && fitsShape(w)) : [];
    return o.order === "shuffled" ? [...shown].sort((a, b) => mixed(a.image + day) - mixed(b.image + day)) : shown;
  });
  // ?work=3 pins one painting for this visit, for looking at how it hangs.
  const pinned = new URLSearchParams(location.search).get("work");
  let work = $derived(list.length ? (pinned !== null && list[Number(pinned) % list.length]) || list[(((Math.floor(now.getTime() / changeEveryMs) + artNav.offset) % list.length) + list.length) % list.length] : undefined);
  // The picture as hung: with any frame the museum photographed round it cut away.
  let hung = $state<{ of: string; src: string } | null>(null);
  $effect(() => {
    const address = work?.image;
    if (!address) return;
    void trimmed(address).then((src) => {
      if (work?.image === address) hung = { of: address, src };
    });
  });
  let picture = $derived(work && hung?.of === work.image ? hung.src : undefined);
  // "With each new painting": the label and the corner show for a few seconds when a
  // painting arrives, then fade, leaving only the picture.
  let briefly = $derived(o.label === "briefly");
  let fresh = $state(true);
  $effect(() => {
    void picture;
    fresh = true;
    const timer = setTimeout(() => (fresh = false), 9000);
    return () => clearTimeout(timer);
  });
</script>

<div class="sb wall-{wall}" class:full={o.size === "full-screen"} class:bezel={bezel} class:whole={bezel && o.fit !== "crop"} style:--grow={o.fit === "whole" ? 1 : 1.3} style:--ar={ratio} class:over-light={o.labelstyle === "light"} class:over-card={o.labelstyle === "card"} class:over-plain={o.labelstyle === "plain"} style:--corner-zoom={({ "extra-small": 0.5, small: 0.7, medium: 1, large: 1.35, "extra-large": 1.75 } as Record<string, number>)[o.cornersize ?? "medium"] ?? 1} style:--label-zoom={({ "extra-small": 0.5, small: 0.7, medium: 1, large: 1.35, "extra-large": 1.75 } as Record<string, number>)[o.labelsize ?? "medium"] ?? 1} class:floats={briefly} class:faded={briefly && !fresh} data-part="Wall" style:--scale={scale} style:--edge={({ none: "0cqh", thin: "2.4cqh", narrow: "5cqh", medium: "9cqh", wide: "15cqh" } as Record<string, string>)[mat] ?? "9cqh"} style:--rimw={RIM[rim] ?? "0cqh"} style:background-color={wallMat ? MAT_COLORS[matColor] : undefined}>
  {#if work}
    <!-- The same picture, blurred, can fill the wall behind it so no screen shape leaves black bars. -->
    {#if wall === "picture" && picture}<img class="backdrop" src={picture} alt="" />{/if}
    {#if rim !== "none"}<div class="rim frame-{rim}"></div>{/if}
    <div class="hang" class:waiting={!picture}>
      <div class="frame frame-{frame}" data-part="Picture">
        <div class="mat mat-{mat} matcolor-{o.matcolor ?? 'white'}">
          <img class="work" src={picture} alt="{work.title} by {work.artist}" style:--ar={ratio} onload={measure} />
        </div>
      </div>
    </div>
    {#if o.label !== "hidden" || corner !== "nothing"}
      <div class="foot">
        {#if o.label !== "hidden"}
          <div class="caption" data-part="Label">
            <b>{work.title}</b>
            <span>{work.artist}{work.date ? `, ${work.date}` : ""}</span>
          </div>
        {/if}
      {#if corner !== "nothing"}
        <div class="corner" data-part="Corner">
          {#if corner.startsWith("clock")}<div class="time">{timeText(now)}</div>{/if}
          {#if corner === "clock-and-date"}<div class="sub">{now.toLocaleDateString(undefined, { weekday: "short", month: "short", day: "numeric" })}</div>{/if}
          {#if corner === "clock-and-weather"}<div class="sub">{s.temperature ? `${s.temperature} ${s.condition ?? ""}` : "Weather not set up"}</div>{/if}
          {#if corner === "weather"}
            <div class="time">{s.temperature ?? "–"}</div>
            <div class="sub">{s.temperature ? s.condition : "Weather not set up"}</div>
          {/if}
          {#if corner === "next-event"}<div class="sub large">{s.next ? `${s.next.title} · ${s.next.time}` : "Nothing coming up"}</div>{/if}
        </div>
      {/if}
      </div>
    {/if}
  {:else}
    <div class="empty">{works.failed ? "The art collection can't be reached right now." : "Hanging the first painting…"}</div>
  {/if}
</div>

<style>
  .sb {
    --frame: 0cqh;
    --mat: 0cqh;
    position: relative;
    box-sizing: border-box;
    width: 100%;
    height: 100%;
    /* a column: the picture takes the room, the label strip sits under it, and the gap
       between them is what keeps the frame off the type */
    padding: 4cqh 4cqw;
    display: flex;
    flex-direction: column;
    gap: 3.5cqh;
    overflow: hidden;
    background: #14110f;
    color: #fff;
  }
  /* Walls. */
  .wall-dark {
    background: radial-gradient(120% 90% at 50% 20%, #3a352f 0%, #1c1916 70%);
  }
  .wall-light {
    background: radial-gradient(120% 90% at 50% 15%, #f3efe7 0%, #d9d3c7 80%);
    color: #2a2622;
  }
  .wall-color {
    background: radial-gradient(120% 90% at 50% 15%, var(--tint-light) 0%, var(--tint-deep) 80%);
  }
  .wall-black {
    background: #000;
  }
  .backdrop {
    position: absolute;
    inset: -8%;
    width: 116%;
    height: 116%;
    object-fit: cover;
    filter: blur(6cqh) brightness(0.42) saturate(1.1);
  }
  /* The picture hangs centred, with room left below for its label when there is one. */
  .hang {
    position: relative;
    container-type: size;
    flex: 1;
    min-height: 0;
    display: flex;
    align-items: center;
    justify-content: center;
  }
  .frame {
    padding: var(--frame);
    box-shadow:
      0 2.2cqh 4.5cqh rgba(0, 0, 0, 0.5),
      0 0.4cqh 0.8cqh rgba(0, 0, 0, 0.35);
  }
  .wall-light .frame {
    box-shadow:
      0 2.2cqh 4cqh rgba(60, 40, 20, 0.28),
      0 0.4cqh 0.8cqh rgba(60, 40, 20, 0.22);
  }
  .frame-black {
    --frame: 1.4cqh;
    background: linear-gradient(135deg, #2b2b2e, #0c0c0d 45%, #1d1d20);
  }
  .frame-white {
    --frame: 1.6cqh;
    background: linear-gradient(135deg, #ffffff, #e4e2dd 50%, #f6f5f2);
  }
  .frame-oak {
    --frame: 2.2cqh;
    background:
      repeating-linear-gradient(92deg, rgba(90, 55, 20, 0.14) 0 0.25cqh, rgba(255, 235, 200, 0.06) 0.25cqh 0.7cqh),
      linear-gradient(135deg, #d9b17c, #b98a52 50%, #cfa36c);
  }
  .frame-walnut {
    --frame: 2.2cqh;
    background:
      repeating-linear-gradient(88deg, rgba(0, 0, 0, 0.2) 0 0.3cqh, rgba(255, 220, 190, 0.05) 0.3cqh 0.8cqh),
      linear-gradient(135deg, #6b4630, #40281a 50%, #5a3a27);
  }
  .frame-gold {
    --frame: 2.6cqh;
    background: linear-gradient(135deg, #f6e3a1 0%, #b98a2e 22%, #f3d98a 45%, #8f6a1f 70%, #e9cf85 100%);
  }
  .frame:not(.frame-none) {
    /* a lit outer edge and a shaded inner lip give the moulding its depth */
    outline: 0.15cqh solid rgba(255, 255, 255, 0.18);
    outline-offset: -0.15cqh;
  }
  .mat {
    padding: var(--mat);
    background: var(--matc, #f7f5f0);
  }
  .frame:not(.frame-none) .mat,
  .mat:not(.mat-none) {
    box-shadow: inset 0 0.25cqh 0.7cqh rgba(0, 0, 0, 0.45);
  }
  .mat-thin { --mat: 1.2cqh; }
  .mat-narrow { --mat: 2.5cqh; }
  .mat-medium { --mat: 5cqh; }
  .mat-wide { --mat: 9cqh; }
  .matcolor-white { --matc: #f8f7f3; }
  .matcolor-cream { --matc: #efe6d2; }
  .matcolor-stone { --matc: #b9b4aa; }
  .matcolor-charcoal { --matc: #3a3a3d; }
  .matcolor-black { --matc: #111113; }
  .work {
    display: block;
    /* As large as its space allows once the frame and mat have taken their share: the
       narrower of the room across and the room down, turned into a width. The units are
       those of the space the picture hangs in. */
    --room-w: calc(100cqw * var(--scale) - 2 * (var(--frame) + var(--mat)));
    --room-h: calc(100cqh * var(--scale) - 2 * (var(--frame) + var(--mat)));
    width: min(var(--room-w), calc(var(--room-h) * var(--ar)));
    height: auto;
  }
  /* Full screen: the painting is the wall. It is cropped to the screen's shape, with no
     frame or mat, and a shade along the bottom keeps the label and clock readable. */
  .full .hang {
    position: absolute;
    inset: 0;
  }
  .full .foot {
    position: absolute;
    left: 3cqmin;
    right: 3cqmin;
    bottom: 3cqmin;
  }
  .full .frame,
  .full .mat {
    padding: 0;
    background: none;
    box-shadow: none;
    outline: none;
    width: 100%;
    height: 100%;
  }
  .full .work {
    width: 100%;
    height: 100%;
    object-fit: cover;
    /* a little above centre: faces and horizons sit there more often than not */
    object-position: 50% 32%;
    box-shadow: none;
  }
  .full .backdrop {
    display: none;
  }
  /* The label and clock float on plates of dark frosted glass, so white type stays readable
     over any painting, light or dark. */
  .full .caption,
  .full .corner {
    z-index: 1;
    box-sizing: border-box;
    padding: 1.6cqh 2.4cqh;
    border-radius: 2.2cqh;
    background: rgba(12, 12, 16, 0.58);
    backdrop-filter: blur(18px) saturate(140%);
    -webkit-backdrop-filter: blur(18px) saturate(140%);
    box-shadow: inset 0 0 0 1px rgba(255, 255, 255, 0.14), 0 1cqh 3cqh rgba(0, 0, 0, 0.35);
    color: #fff;
    text-shadow: none;
  }
  .full .caption span,
  .full .sub {
    opacity: 0.9;
  }
  /* nothing is hung until the picture has been examined and trimmed */
  .hang.waiting {
    visibility: hidden;
  }
  /* where frame meets mat: the frame's inner lip casts a line of shade onto the mat */
  .frame:not(.frame-none) .mat {
    box-shadow: inset 0 0 0 0.12cqh rgba(0, 0, 0, 0.28), inset 0 0.5cqh 1.1cqh rgba(0, 0, 0, 0.3);
  }
  .mat:not(.mat-none) .work {
    /* the bevel where the mat is cut */
    box-shadow: 0 0 0 0.18cqh rgba(255, 255, 255, 0.55), 0 0 0.5cqh rgba(0, 0, 0, 0.35);
  }
  /* The strip under the picture: the label on the left, running to as many lines as its
     title needs, and the clock on the right. */
  .foot {
    position: relative;
    z-index: 1;
    flex: none;
    display: flex;
    align-items: flex-end;
    justify-content: space-between;
    gap: 4cqw;
  }
  .caption {
    min-width: 0;
    display: flex;
    flex-direction: column;
    gap: 0.4cqh;
  }
  .wall-picture .caption,
  .wall-picture .corner {
    text-shadow: 0 0.2cqh 1.2cqh rgba(0, 0, 0, 0.6);
  }
  .caption b {
    font-size: max(3.8cqh, 1rem);
    font-weight: 700;
    line-height: 1.15;
    text-wrap: balance;
  }
  .caption span {
    font-size: max(3cqh, 0.9rem);
    font-weight: 500;
    opacity: 0.85;
  }
  .corner {
    flex: none;
    margin-left: auto;
    text-align: right;
  }
  .sub {
    font-size: max(3cqh, 0.9rem);
    font-weight: 600;
    opacity: 0.85;
  }
  .sub.large {
    font-size: max(3.8cqh, 1rem);
  }
  .time {
    font-family: var(--font-rounded);
    font-size: max(7cqh, 1.4rem);
    line-height: 1;
    font-weight: 700;
  }
  .empty {
    position: absolute;
    inset: 0;
    display: flex;
    align-items: center;
    justify-content: center;
    font-size: max(4cqh, 1rem);
    font-weight: 600;
    opacity: 0.8;
  }
  /* Bezel: the screen's own edge is the frame. The mat is the wall, the same width all
     round, and the painting fills the window cut in it, cropped to the window's shape as a
     picture-frame television does. A fine bevel marks the cut. */
  .sb.bezel:not(.full) {
    padding: calc(var(--edge) + var(--rimw));
    gap: 2.5cqh;
  }
  .bezel:not(.full) .frame,
  .bezel:not(.full) .mat {
    width: 100%;
    height: 100%;
    padding: 0;
    box-shadow: none;
    background: none;
  }
  .bezel:not(.full) .work {
    width: 100%;
    height: 100%;
    object-fit: cover;
    object-position: 50% 40%;
    box-shadow: none;
  }
  /* A mat is board, not paint: it has a faint grain, and falls a little darker toward its
     edges where the frame shades it. */
  .sb.bezel:not(.full) {
    background-image:
      radial-gradient(ellipse at 50% 45%, rgba(255, 255, 255, 0.05), rgba(0, 0, 0, 0.07) 100%),
      url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='220' height='220'%3E%3Cfilter id='n'%3E%3CfeTurbulence type='fractalNoise' baseFrequency='0.9' numOctaves='3' seed='4'/%3E%3CfeColorMatrix values='0 0 0 0 0.5  0 0 0 0 0.5  0 0 0 0 0.5  0 0 0 0.09 0'/%3E%3C/filter%3E%3Crect width='220' height='220' filter='url(%23n)'/%3E%3C/svg%3E");
    background-blend-mode: normal, multiply;
  }
  /* Its window is cut at a slant, which shows the board's pale core as a narrow bevel: the
     upper face in shade, the lower one catching the light. The picture lies behind the
     mat, so the mat's shadow falls onto it along the top and the left. */
  .bezel:not(.full) .mat {
    position: relative;
    box-sizing: border-box;
    border: 0.55cqh solid;
    border-color: #dedbd3 #fbfaf6 #ffffff #ecebe5;
    outline: 1px solid rgba(0, 0, 0, 0.14);
  }
  .bezel:not(.full) .mat::after {
    content: "";
    position: absolute;
    inset: 0;
    pointer-events: none;
    box-shadow:
      inset 0 0 0 1px rgba(0, 0, 0, 0.28),
      inset 0 0.7cqh 1.1cqh -0.2cqh rgba(0, 0, 0, 0.5),
      inset 0.45cqh 0 0.9cqh -0.3cqh rgba(0, 0, 0, 0.32);
  }
  /* with something written beneath, the bottom of the mat is already deep enough */
  .sb.bezel:not(.full):has(.foot) {
    padding-bottom: calc(var(--edge) * 0.45 + var(--rimw) + 1.5cqh);
  }
  /* Shown briefly: the label and corner lie over the picture on dark plates, taking no room
     of their own, and fade out. In the editor they stay, so they can be tapped. */
  .floats:not(.full) .foot {
    position: absolute;
    left: calc(var(--edge, 4cqh) + var(--rimw, 0cqh) + 2.5cqh);
    right: calc(var(--edge, 4cqh) + var(--rimw, 0cqh) + 2.5cqh);
    bottom: calc(var(--edge, 4cqh) + var(--rimw, 0cqh) + 2.5cqh);
    z-index: 2;
  }
  .sb.floats:not(.full):not(.bezel) .foot {
    left: 4cqw;
    right: 4cqw;
    bottom: 4cqh;
  }
  .sb.bezel.floats:not(.full) {
    padding-bottom: calc(var(--edge) + var(--rimw));
  }
  .floats:not(.full) .caption,
  .floats:not(.full) .corner {
    box-sizing: border-box;
    padding: 1.6cqh 2.4cqh;
    border-radius: 2.2cqh;
    background: rgba(12, 12, 16, 0.58);
    backdrop-filter: blur(18px) saturate(140%);
    -webkit-backdrop-filter: blur(18px) saturate(140%);
    color: #fff;
  }
  .floats .foot {
    transition: opacity 1.6s ease;
  }
  .faded:not(:global(.live-preview *)) .foot {
    opacity: 0;
    pointer-events: none;
  }
  /* The frame round the edge of the screen: a ring of the chosen moulding. */
  .rim {
    position: absolute;
    inset: 0;
    z-index: 3;
    padding: var(--rimw);
    pointer-events: none;
    -webkit-mask:
      linear-gradient(#000 0 0) content-box,
      linear-gradient(#000 0 0);
    mask:
      linear-gradient(#000 0 0) content-box,
      linear-gradient(#000 0 0);
    -webkit-mask-composite: xor;
    mask-composite: exclude;
  }
  /* the shade the moulding throws on what it holds */
  .sb.bezel:not(.full)::after {
    content: "";
    position: absolute;
    inset: var(--rimw);
    pointer-events: none;
    box-shadow: inset 0 0.3cqh 1.2cqh rgba(0, 0, 0, 0.35);
  }
  /* A black frame at the screen's edge is flat black, so it runs into the screen's own
     black surround instead of standing apart from it. */
  .rim.frame-black {
    background: #000;
  }
  /* The label's size, and what it lies on when it floats over the picture. */
  .caption {
    zoom: var(--label-zoom, 1);
  }
  .corner {
    zoom: var(--corner-zoom, 1);
  }
  .sb.over-light:is(.full, .floats) :is(.caption, .corner) {
    background: rgba(250, 249, 245, 0.84);
    color: #1d1b18;
    box-shadow: inset 0 0 0 1px rgba(255, 255, 255, 0.6), 0 1cqh 3cqh rgba(0, 0, 0, 0.25);
  }
  .sb.over-card:is(.full, .floats) :is(.caption, .corner) {
    background: #f4efe4;
    color: #2a2622;
    border-radius: 0.5cqh;
    backdrop-filter: none;
    -webkit-backdrop-filter: none;
    font-family: "Fraunces", "Iowan Old Style", Georgia, serif;
    box-shadow: 0 0.2cqh 0.4cqh rgba(0, 0, 0, 0.35), 0 1.2cqh 3cqh rgba(0, 0, 0, 0.3);
  }
  .sb.over-plain:is(.full, .floats) :is(.caption, .corner) {
    background: none;
    box-shadow: none;
    backdrop-filter: none;
    -webkit-backdrop-filter: none;
    padding: 0;
    color: #fff;
    text-shadow: 0 0.2cqh 0.6cqh rgba(0, 0, 0, 0.85), 0 0 2.4cqh rgba(0, 0, 0, 0.6);
  }
  .sb:is(.over-light, .over-card):is(.full, .floats) :is(.caption, .corner),
  .sb:is(.over-light, .over-card):is(.full, .floats) :is(.caption, .corner) :global(*) {
    text-shadow: none;
  }
  .sb:is(.over-light, .over-card):is(.full, .floats) :is(.caption span, .sub) {
    color: inherit;
    opacity: 0.75;
  }
  /* Framed to the screen, whole painting: the window takes the painting's own shape, as
     large as the mat allows, so nothing of it is cut off. The mat is wider where the
     painting is narrower than the screen. */
  .bezel.whole:not(.full) .frame {
    width: auto;
    height: auto;
  }
  /* "Trimmed a little" lets the window be up to --grow times wider (or taller) than the
     painting, losing a little of it to bring the mat nearer to even; "whole" allows none. */
  .bezel.whole:not(.full) .mat {
    width: min(100cqw, calc(100cqh * var(--ar) * var(--grow)));
    height: min(100cqh, calc(100cqw * var(--grow) / var(--ar)));
  }
  /* ...and labels that float keep to the painting, wherever its window has come to lie. */
  .sb.bezel.whole.floats:not(.full) .foot {
    --pad: calc(var(--edge) + var(--rimw));
    --room-w: calc(100cqw - 2 * var(--pad));
    --room-h: calc(100cqh - 2 * var(--pad));
    --pic-w: min(var(--room-w), calc(var(--room-h) * var(--ar) * var(--grow)));
    --pic-h: min(var(--room-h), calc(var(--room-w) * var(--grow) / var(--ar)));
    left: calc(50% - var(--pic-w) / 2 + 2.5cqh);
    right: calc(50% - var(--pic-w) / 2 + 2.5cqh);
    bottom: calc(var(--pad) + (var(--room-h) - var(--pic-h)) / 2 + 2.5cqh);
  }
  /* A painting narrower than the screen leaves deep mat at its sides. A sliver of mat above
     and below it then looks cut short, so the top and bottom grow with the sides, up to a
     point: a sixth of the room left over across. */
  .sb.bezel.whole:not(.full) {
    --pad: calc(var(--edge) + var(--rimw));
    --spare: calc((100cqw - 2 * var(--pad)) - (100cqh - 2 * var(--pad)) * var(--ar) * var(--grow));
    --lift: clamp(0cqh, calc(var(--spare) / 6), 6.5cqh);
    padding-top: calc(var(--pad) + var(--lift));
  }
  .sb.bezel.whole:not(.full):not(:has(.foot)),
  .sb.bezel.whole.floats:not(.full) {
    padding-bottom: calc(var(--pad) + var(--lift));
  }
  .sb.bezel.whole.floats:not(.full) .foot {
    --room-h: calc(100cqh - 2 * var(--pad) - 2 * var(--lift));
    bottom: calc(var(--pad) + var(--lift) + (var(--room-h) - var(--pic-h)) / 2 + 2.5cqh);
  }
  /* The corner is built to the label's measure: with a line under it, the time is set so the
     two lines stand as tall as a title and its painter; on plates, both plates are made
     the same height, whatever each holds. */
  .time:not(:only-child) {
    font-size: max(4.8cqh, 1.1rem);
  }
  .sb:is(.full, .floats) .foot {
    align-items: stretch;
  }
  .sb:is(.full, .floats) :is(.caption, .corner) {
    display: flex;
    flex-direction: column;
    justify-content: center;
  }
</style>

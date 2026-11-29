<script lang="ts">
  // A small picture of the weather, drawn in the same solid white as the other tile icons.
  let { condition, size = "2.3rem" }: { condition: string; size?: string } = $props();
  let kind = $derived(
    /lightning/.test(condition) ? "storm"
    : /snow|hail/.test(condition) ? "snow"
    : /rain|pour/.test(condition) ? "rain"
    : /fog/.test(condition) ? "fog"
    : /partly/.test(condition) ? "partly"
    : /cloud|wind/.test(condition) ? "cloud"
    : /night/.test(condition) ? "moon"
    : "sun",
  );
  const CLOUD = "M7 18.5a4.5 4.5 0 0 1-.6-8.96 5.5 5.5 0 0 1 10.74 1.02A4 4 0 0 1 17 18.5H7z";
</script>

<svg viewBox="0 0 24 24" width={size} height={size} aria-hidden="true" style="flex-shrink: 0">
  {#if kind === "sun"}
    <circle cx="12" cy="12" r="4.6" fill="#ffd60a" />
    <g stroke="#ffd60a" stroke-width="1.7" stroke-linecap="round">
      {#each [0, 45, 90, 135, 180, 225, 270, 315] as a (a)}<line x1="12" y1="2.2" x2="12" y2="4.4" transform="rotate({a} 12 12)" />{/each}
    </g>
  {:else if kind === "moon"}
    <path d="M20.5 14.5A8.5 8.5 0 0 1 9.5 3.5a.75.75 0 0 0-.95-.95 9.5 9.5 0 1 0 12.9 12.9.75.75 0 0 0-.95-.95z" fill="#e6ebff" />
  {:else if kind === "partly"}
    <circle cx="16.5" cy="8" r="3.6" fill="#ffd60a" />
    <path d={CLOUD} fill="currentColor" transform="translate(-1.5 1.5)" />
  {:else if kind === "cloud"}
    <path d={CLOUD} fill="currentColor" transform="translate(0 -1)" />
  {:else if kind === "fog"}
    <path d={CLOUD} fill="currentColor" opacity="0.7" transform="translate(0 -4.5)" />
    <g stroke="currentColor" stroke-width="1.6" stroke-linecap="round"><line x1="4" y1="17" x2="20" y2="17" /><line x1="6.5" y1="20.5" x2="17.5" y2="20.5" /></g>
  {:else}
    <path d={CLOUD} fill="currentColor" transform="translate(0 -4.5)" />
    {#if kind === "rain"}
      <g stroke="#64b5ff" stroke-width="1.8" stroke-linecap="round"><line x1="8.5" y1="16.5" x2="7.3" y2="20" /><line x1="12.5" y1="16.5" x2="11.3" y2="21" /><line x1="16.5" y1="16.5" x2="15.3" y2="20" /></g>
    {:else if kind === "snow"}
      <g fill="#dbeeff"><circle cx="8" cy="17.5" r="1.1" /><circle cx="12" cy="20" r="1.1" /><circle cx="16" cy="17.5" r="1.1" /></g>
    {:else}
      <path d="M13 15l-3.2 4.2h2.6L11 22.5l4.4-5h-2.7L14.2 15z" fill="#ffd60a" />
    {/if}
  {/if}
</svg>

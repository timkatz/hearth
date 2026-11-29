<script lang="ts">
  // The time as a sentence. The words that carry the time are bright; the rest recede.
  import { timeText } from "../../lib/format";
  import { timeInWords } from "../../lib/words";
  import type { StandbyProps } from "../types";

  let { now }: StandbyProps = $props();
  const QUIET = new Set(["it's", "past", "to", "o'clock"]);
  let words = $derived(timeInWords(now.getHours(), now.getMinutes()).split(" "));
</script>

<div class="sb wp-silk">
  <p>
    {#each words as word, i (i)}
      <span class:quiet={QUIET.has(word.toLowerCase())}>{word}</span>{" "}
    {/each}
  </p>
  <div class="foot">
    <span>{now.toLocaleDateString(undefined, { weekday: "long", month: "long", day: "numeric" })}</span>
    <span>{timeText(now)}</span>
  </div>
</div>

<style>
  .sb {
    box-sizing: border-box;
    width: 100%;
    height: 100%;
    padding: 7cqh 7cqw 6cqh;
    display: flex;
    flex-direction: column;
    justify-content: space-between;
  }
  p {
    margin: auto 0;
    max-width: 13ch;
    font-size: min(24cqh, 14cqw);
    line-height: 0.98;
    font-weight: 800;
    letter-spacing: -0.035em;
    text-wrap: balance;
  }
  .quiet {
    color: rgba(255, 255, 255, 0.5);
  }
  .foot {
    display: flex;
    justify-content: space-between;
    font-size: max(4cqh, 1rem);
    font-weight: 600;
  }
</style>

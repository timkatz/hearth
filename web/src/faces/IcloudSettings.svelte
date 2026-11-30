<script lang="ts">
  // Sign in to an Apple Account so its calendars and reminders can be shown.
  // The password goes to the iCloud helper on the server, which keeps it in the keychain.
  import { onMount } from "svelte";

  interface Status {
    running: boolean;
    signedIn: boolean;
    needsCode: boolean;
    account: string | null;
  }

  let status = $state<Status | null>(null);
  let checked = $state(false);
  let email = $state("");
  let password = $state("");
  let code = $state("");
  let busy = $state(false);
  let message = $state<string | null>(null);

  const MESSAGES: Record<string, string> = {
    bad_password: "Apple didn't accept that email and password.",
    wrong_code: "Apple didn't accept that code. Check the newest one on your device.",
    unreachable: "iCloud on the server isn't answering. Try again in a moment.",
    signed_out: "Sign in again first.",
  };

  async function refresh() {
    status = await fetch("/api/icloud/status").then((r) => r.json()).catch(() => null);
    checked = true;
  }
  // The server starts iCloud itself, and after a restart it may sign back in on its own a
  // while later, so keep asking until signed in.
  onMount(() => {
    void refresh();
    const timer = setInterval(() => !status?.signedIn && !busy && void refresh(), 3000);
    return () => clearInterval(timer);
  });

  async function send(step: "signin" | "code" | "signout", body: unknown) {
    busy = true;
    message = null;
    const result = await fetch(`/api/icloud/${step}`, {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify(body),
    })
      .then((r) => r.json())
      .catch(() => ({ state: "unreachable" }));
    message = MESSAGES[result.state] ?? null;
    password = "";
    code = "";
    await refresh();
    busy = false;
  }
</script>

<div class="group">
  <span class="label">iCloud</span>
  {#if !checked}
    <p class="note">Checking…</p>
  {:else if !status?.running}
    <p class="note">iCloud is starting on the server. This usually takes a few seconds; if it stays like this, the server's log says why.</p>
  {:else if status.signedIn}
    <div class="row signed">
      <p class="note"><span class="dot"></span>Signed in as {status.account}. Its lists and calendars are now choices in the Shared list and Upcoming events widgets.</p>
      <button class="plain" disabled={busy} onclick={() => send("signout", {})}>Sign out</button>
    </div>
  {:else if status.needsCode}
    <form onsubmit={(event) => { event.preventDefault(); void send("code", { code }); }}>
      <p class="note">Enter the six-digit code Apple showed on your trusted device.</p>
      <div class="row">
        <input type="text" inputmode="numeric" autocomplete="one-time-code" maxlength="6" placeholder="Code" aria-label="Verification code" bind:value={code} />
        <button class="plain" disabled={busy || code.length < 6}>{busy ? "Checking…" : "Verify"}</button>
      </div>
    </form>
  {:else}
    <form onsubmit={(event) => { event.preventDefault(); void send("signin", { email, password }); }}>
      <div class="row">
        <input type="text" inputmode="email" autocomplete="username" placeholder="Apple Account email" aria-label="Apple Account email" bind:value={email} />
        <input type="password" autocomplete="current-password" placeholder="Password" aria-label="Password" bind:value={password} />
        <button class="plain" disabled={busy || !email || !password}>{busy ? "Signing in…" : "Sign in"}</button>
      </div>
    </form>
  {/if}
  {#if message}<p class="note warn">{message}</p>{/if}
</div>

<style>
  form {
    display: flex;
    flex-direction: column;
    gap: 0.5rem;
  }
  .row {
    align-items: center;
  }
  .row input {
    flex: 2;
    min-width: 0;
  }
  .row .plain {
    flex: 1;
  }
  .signed .note {
    flex: 3;
  }
  .note {
    margin: 0;
    font-size: 0.9375rem;
    line-height: 1.35;
    color: var(--label-2);
  }
  .note.warn {
    color: #ffb340;
  }
  .dot {
    display: inline-block;
    width: 0.65rem;
    height: 0.65rem;
    margin-right: 0.45rem;
    border-radius: 50%;
    background: #30d158;
  }
  /* The sheet styles text fields; a password field should match them. */
  input[type="password"] {
    height: 2.5rem;
    padding: 0 0.85rem;
    border: 0;
    border-radius: var(--r-control);
    background: var(--fill);
    color: #fff;
    font: inherit;
    font-size: 1rem;
  }
</style>
